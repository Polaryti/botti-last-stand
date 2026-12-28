extends Node
var checks := 0
var failures := 0
var w: World
var p: Player
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", message)
func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame
func _ready() -> void:
	seed(38142)
	Game.quality = 0
	Game.force_weather = Weather.Kind.CLEAR
	Game.player_class = "heavy"
	Game.night_map = "village"
	w = World.new()
	add_child(w)
	w.setup(Game.Mode.NIGHT)
	w.director.running = false
	for z: Zombie in w.zombies.duplicate(): z.release()
	p = w.player
	p.set_physics_process(false)
	p.position = Vector3(0, w.ground_at(Vector3(0, 0, 36)), 36)
	p.guard_left = 0
	if OS.get_environment("ONLY") == "fingers":
		var hud := Hud.new()
		hud.player = p
		hud.size = Vector2(1280, 720)
		add_child(hud)
		hud._layout()
		_test_held_fingers(hud, p)
		print("RESULT: %d checks, %d failures" % [checks, failures])
		get_tree().quit()
		return
	if OS.get_environment("ONLY") in ["lands", "speed", "bars", "classes", "pressure"]:
		if OS.get_environment("ONLY") == "lands":
			await preload("res://tests/two_lands_checks.gd").new(self).run()
		else:
			await load("res://tests/%s_checks.gd" % {"bars": "bar", "classes": "class", "speed": "speed", "pressure": "pressure"}[OS.get_environment("ONLY")]).new(self).run()
		print("RESULT: %d checks, %d failures" % [checks, failures])
		get_tree().quit()
		return
	_morning()
	await _ui_initialization()
	_codex_and_concealment()
	_prices()
	_store_upgrades()
	_heavy()
	await _snakes()
	await _wood_and_gates()
	await _traversal()
	_music_and_polish()
	await _after_0212()
	await _beyond_weapons()
	await _together_store_and_dawn()
	await _maps_weather_and_balance()
	await _requests_1116()
	await _vael_weapons()
	await _port_vael()
	await _fontanova()
	await _selvaria()
	await _campanara()
	_after_a_crash()
	await _island_aid()
	_lingo()
	await _astravale()
	await preload("res://tests/two_lands_checks.gd").new(self).run()
	await preload("res://tests/speed_checks.gd").new(self).run()
	await preload("res://tests/bar_checks.gd").new(self).run()
	await preload("res://tests/pressure_checks.gd").new(self).run()
	await preload("res://tests/class_checks.gd").new(self).run()
	_grain()
	await _selva_kept()
	await _drowned_court()
	await _coastal_campaign()
	await _feedback_and_numbers()
	await _wilds_of_mesenlla()
	await _attack_pacing()
	await _graphics_round()
	_text_audit()
	Net.leave()
	w.queue_free()
	await frames(2)
	Sfx.stop_all()
	OS.delay_msec(120)
	await get_tree().create_timer(0.15).timeout
	print("RESULT: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)
func _prices() -> void:
	check(ClassDefs.price("monk") == 920 and ClassDefs.price("artificer") == 598, "both original Store classes cost exactly 15% more")
	# Adept is back: sold again, offered to those who own it, and its code opens it.
	var had_adept := Game.unlocked.has("adept")
	var had_class := Game.player_class
	Game.unlocked.erase("adept")
	check(not ClassDefs.disabled("adept") and ClassDefs.for_sale().has("adept") and ClassDefs.price("adept") == 1150, "Adept is in the Store again, for 1,150")
	Game.doubloons = 5000
	check(Game.buy_class("adept") and Game.doubloons == 3850 and Game.owns_class("adept"), "and can be bought")
	check(CodexPanel.acquisition("adept") != "Not available at this time.", "the Codex no longer says it is unavailable")
	check(ClassDefs.available().has("adept"), "a phone that owns it can pick it")
	Game.player_class = "adept"
	Game.save_settings()
	Game.load_settings()
	check(Game.player_class == "adept", "a saved Adept choice stays Adept")
	check(Net.class_slot_available("adept", 1), "and it can be taken in a game together")
	Game.player_class = had_class
	if not had_adept:
		Game.unlocked.erase("adept")
	Game.save_settings()
	check(MistStorm.GAP <= 15.0 and MistStorm.TWO_FROM <= 360.0, "Mist Storms follow each other closely, and two can rage at once later in the night")
func _heavy() -> void:
	Game.owned_items["oathkeeper"] = true
	p.spec_id = "guardian"
	p.mods["dodge"] = 0.0
	p.hp = p.max_hp()
	for i in 9: p.hurt(1.0, p.position + Vector3.FORWARD * 3)
	check(p.oath_reserve == 20, "Oathkeeper caps its reserve even under repeated blocked attacks")
	p.hp = p.max_hp() - 50
	w.spawn_ally("ghost", p.position + Vector3.RIGHT * 2, 20)
	var ally: Ally = w.allies.back()
	ally.set_physics_process(false)
	ally.hp = 50
	p.raise_dome()
	check(p.oath_reserve == 0 and is_equal_approx(p.hp, p.max_hp() - 30), "Dome spends its healing reserve exactly once")
	check(ally.hp == 70 and ally.guarded > 0, "Oathkeeper mends and protects a nearby summon")
	var old := p.hp
	p.raise_dome()
	check(p.hp == old, "an empty reserve does not repeat its healing")
	p.flags.clear()
	p.guard_left = 0
	p.dome_left = 0
	p.hp = p.max_hp() - 30
	var at := p.position + Vector3.FORWARD * 3
	w.spawn_zombie("normal", at + Vector3.RIGHT)
	var enemy: Zombie = w.zombies.back()
	enemy.set_physics_process(false)
	enemy.hp = 1000
	HeavyArts.last_rites(p, at)
	check(p.hp == p.max_hp() - 20 and enemy.burn_time > 0, "Last Rites mends nearby allies and ignites nearby enemies")
	p.position = Vector3(0, w.ground_at(Vector3(0, 0, 36)), 36)
	p.rotation.y = 0
	p.head.rotation.x = 0
	enemy.position = p.position + Vector3.FORWARD * 8
	enemy.hp = 1000
	var before := enemy.hp
	HeavyArts.faultline(p)
	check(enemy.hp < before and enemy._slow > 0, "Faultline reaches and slows enemies beyond melee range")
	w.spawn_zombie("normal", p.position + Vector3(4, 0, -7))
	var side: Zombie = w.zombies.back()
	side.set_physics_process(false)
	side.hp = 1000
	HeavyArts.faultline(p)
	check(side.hp == 1000, "Faultline does not damage enemies beside its corridor")
	var tree: Dictionary = AbilityData.tree("heavy")
	var quake: Dictionary = tree["specs"][2]["final"]["on"][0]
	check(quake["when"] == "melee_swing", "Earthbreaker counts connecting swings rather than each victim")
	w.remove_ally(ally)
	for z: Zombie in w.zombies.duplicate(): z.release()
func _snakes() -> void:
	w.spawn_ally("snake", p.position + Vector3.RIGHT * 3, 20)
	var snake: Ally = w.allies.back()
	snake.set_physics_process(false)
	check(snake._snake != null and snake._legs.is_empty(), "a legless snake has its own body animator")
	snake._move_wolf(0.1, true)
	snake._snake._process(0.2)
	check(snake._snake.motion > 0 and snake._snake.look.get_shader_parameter("phase") > 0, "movement drives a travelling snake body wave")
	snake._attack_left = 0.25
	snake._move_wolf(0.1, false)
	snake._snake._process(0.1)
	check(snake._snake.bite > 0, "snake bites animate their head strike")
	w.remove_ally(snake)
	w.spawn_ally("snake", p.position, 20)
	snake = w.allies.back()
	snake.set_physics_process(false)
	check(not snake.net_biting and snake._snake.bite == 0, "a reused snake does not inherit an old attack pose")
	w.remove_ally(snake)
	var b := PackedByteArray()
	b.resize(10)
	b.encode_u8(0, 77)
	b.encode_u8(1, Ally.KINDS.find("snake") | 128)
	b.encode_s16(2, 300)
	b.encode_s16(4, 0)
	b.encode_s16(6, 3600)
	w.net_remote_allies(91, b)
	var remote: Ally = w._remote_allies["91:77"]
	remote.set_physics_process(false)
	remote._physics_process(0.016)
	check(remote.kind == "snake" and remote.net_biting and remote._snake.biting, "remote snake packets preserve both the species and bite animation")
	w.forget_peer_allies(91)
	await frames(2)
func _wood_and_gates() -> void:
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var fw := World.new()
	space.add_child(fw)
	fw.setup(Game.Mode.FORT)
	fw.director.running = false
	fw.player.set_physics_process(false)
	for z: Zombie in fw.zombies.duplicate(): z.release()
	for item: Pickup in fw.pickups.duplicate(): fw.remove_pickup(item)
	check(fw.forest_wood_spots.size() > 20, "Fort has many reachable woodland supply sites")
	var failures_before := failures
	for sample in 80:
		fw.stock_wood()
		check(fw.pickups.size() == 1, "one firewood bundle spawns per stock operation")
		for item: Pickup in fw.pickups.duplicate():
			for gate: Dictionary in fw.fort.gates:
				check(Vector2(item.position.x - gate["at"].x, item.position.z - gate["at"].z).length() >= World.WOOD_NEAR_GATE_CLEARANCE, "firewood stays out of every gateway")
			check(not fw.fort.inside(item.position) and fw.grid.is_free(fw.grid.to_cell(item.position)), "firewood stands on traversable ground outside the fort")
			fw.remove_pickup(item)
	check(failures == failures_before, "the wood policy holds across repeated replenishment")
	check(fw.near_wood_spots.size() > 40 and fw.field_wood_spots.size() > 40, "there is room for wood by the walls (%d) and out in the field (%d)" % [fw.near_wood_spots.size(), fw.field_wood_spots.size()])
	# The labels lie flat on the wall above each gateway, reading outwards and inwards.
	for g: Dictionary in fw.fort.gates:
		var outer: Label3D = g["requirement"]
		var inner: Label3D = g["inner_requirement"]
		var dir: Vector3 = g["dir"]
		check(outer.billboard == BaseMaterial3D.BILLBOARD_DISABLED and outer.global_basis.z.dot(dir) > 0.99 and inner.global_basis.z.dot(-dir) > 0.99, "gate %d's wood labels face out and in" % g["i"])
		var off: float = (outer.global_position - (g["at"] as Vector3)).dot(dir)
		check(off > Fort.WALL_T * 0.5 and off < Fort.WALL_T * 0.5 + 0.2 and outer.global_position.y > Fort.GATE_H and outer.global_position.y < Fort.WALL_H, "gate %d's label sits on the wall face above the gateway" % g["i"])
	# Zombies are sent evenly against the four gates, and rise on their gate's side.
	fw.director.running = false
	var per_gate := [0, 0, 0, 0]
	var on_side := 0
	var risen := 0
	for k in 40:
		if not fw.spawn_zombie("normal"):
			continue
		var z: Zombie = fw.zombies.back()
		risen += 1
		per_gate[z.fort_gate] += 1
		var d: Vector3 = Fort.DIRS[z.fort_gate]
		if Vector2(z.position.x, z.position.z).normalized().dot(Vector2(d.x, d.z)) > 0.6:
			on_side += 1
	check(risen >= 8 and per_gate.max() - per_gate.min() <= 1, "zombies are split evenly across the gates: %s" % str(per_gate))
	check(on_side >= risen - 1, "and rise on their own gate's side (%d of %d)" % [on_side, risen])
	# A breach at one gate draws only the zombies sent there, and about a quarter of the rest.
	var west: Dictionary = fw.fort.gates[3]
	west["hp"] = 0.0
	fw.fort._set_closed(west, false)
	var diverted := 0
	var others := 0
	for z: Zombie in fw.zombies:
		if z.fort_gate == 3:
			continue
		others += 1
		if fw.fort.gate_for(z)["i"] == 3:
			diverted += 1
	check(diverted <= others * 0.5, "an open gate does not pull the whole horde (%d of %d)" % [diverted, others])
	for z: Zombie in fw.zombies.duplicate(): z.release()
	west["hp"] = Fort.GATE_HP
	fw.fort._set_closed(west, true)
	var gate: Dictionary = fw.fort.gates[0]
	gate["hp"] = 770.0
	fw.fort._show_gate(gate)
	check((gate["requirement"] as Label3D).text == "3 WOOD\nto repair" and (gate["inner_requirement"] as Label3D).visible, "both gate faces show the correct repair cost")
	gate["hp"] = Fort.GATE_HP
	fw.fort._show_gate(gate)
	check(not (gate["requirement"] as Label3D).visible, "a fully repaired gate hides its requirement")
	gate["hp"] = Fort.GATE_HP * 0.5
	fw.fort._set_closed(gate, false)
	fw.player.position = gate["at"]
	fw.fort.repair(0, 100)
	check(not gate["closed"], "a repaired gate cannot close on a player in its doorway")
	fw.player.position = Vector3.ZERO
	fw.fort._process(0)
	check(gate["closed"], "the gate closes once its doorway is clear")
	# Bots use player-sized side doors even though the shared enemy grid blocks them.
	var info := {"name": "Woodrunner", "class": "infantry", "team": 0}
	var body := Avatar.new(fw, Net.BOT_BASE + 90, info)
	fw.add_child(body)
	var bot := BotPlayer.new(fw, body, info)
	fw.add_child(bot)
	await frames(3)
	bot.set_physics_process(false)
	bot.pawn.set_physics_process(false)
	bot.pawn.position = Vector3(15, 0.05, -20)
	for goal: Vector3 in [Vector3(15, 0, -52), Vector3(15, 0, -20)]:
		bot._goal = goal
		bot._has_goal = true
		bot._repath = 0.0
		bot._fort_cross = Vector3.INF
		for tick in 700:
			if Vector2(bot.pawn.position.x - goal.x, bot.pawn.position.z - goal.z).length() < 1.2: break
			var dir := bot._walk_dir(0.016)
			bot.pawn.velocity = dir * 8 + Vector3.DOWN * 3
			bot.pawn.move_and_slide()
			await frames(1)
		check(Vector2(bot.pawn.position.x - goal.x, bot.pawn.position.z - goal.z).length() < 1.5, "a wood-gathering bot traverses the side door to %s (ended %s)" % [goal, bot.pawn.position])
	space.queue_free()
	await frames(2)

func _walk_surface(pawn: Player, from: Vector3, toward: Vector3, label: String) -> void:
	pawn.position = from + Vector3.UP * 0.25
	var direction := Vector3(toward.x - from.x, 0, toward.z - from.z).normalized()
	for tick in 900:
		if Vector2(pawn.position.x - toward.x, pawn.position.z - toward.z).length() < 0.8: break
		pawn.velocity = direction * 6 + Vector3.DOWN * 4
		pawn.move_and_slide()
		await frames(1)
	check(Vector2(pawn.position.x - toward.x, pawn.position.z - toward.z).length() < 1.0 and pawn.position.y > toward.y - 1.0, label + " ended " + str(pawn.position))

func _traversal() -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	add_child(viewport)
	Game.night_map = "mists"
	var mist := World.new()
	viewport.add_child(mist)
	mist.setup(Game.Mode.NIGHT)
	mist.director.running = false
	for z: Zombie in mist.zombies.duplicate(): z.release()
	var pawn := mist.player
	pawn.set_physics_process(false)
	await frames(3)
	for ramp: Array in MapIslands.RAMPS:
		await _walk_surface(pawn, ramp[0], ramp[1], "ascending shelf ramp")
		await _walk_surface(pawn, ramp[1], ramp[0], "descending shelf ramp")
	for shrine: Array in MapIslands.ROTUNDAS:
		var centre: Vector2 = shrine[0]
		for n in 4:
			var dir := Vector2(cos(n * PI / 2), sin(n * PI / 2))
			var at := centre + dir * (float(shrine[1]) + 4)
			var from := Vector3(at.x, mist.ground_at(Vector3(at.x, 0, at.y)), at.y)
			await _walk_surface(pawn, from, Vector3(centre.x, float(shrine[3]) + MapIslands.ROTUNDA_RISE, centre.y), "open shrine approach")
	for pair: Array in MapIslands.JOINED:
		var from: Vector4 = MapIslands.ISLANDS[pair[0]]
		var to: Vector4 = MapIslands.ISLANDS[pair[1]]
		var start := mist.grid.to_world(mist.grid.nearest_free(mist.grid.to_cell(Vector3(from.x, 0, from.y))))
		var end := mist.grid.nearest_free(mist.grid.to_cell(Vector3(to.x, 0, to.y)))
		check(mist.grid.flood(start).has(end), "bots and mobs can traverse joined islands %s" % str(pair))
	check(mist.map_marks.size() >= MapIslands.ISLANDS.size(), "every Mists zone has a map label")
	viewport.queue_free()
	await frames(2)

func _store_upgrades() -> void:
	for id: String in ["oathkeeper", "last_rites", "faultline"]:
		check(ShopDefs.for_class("heavy").has(id), "Heavy upgrade is listed in the Store: " + id)
		Game.owned_items.erase(id)
		var price := int(ShopDefs.ITEMS[id]["price"])
		Game.doubloons = price - 1
		check(not Game.buy_item(id), "purchase rejects insufficient funds: " + id)
		Game.doubloons = price
		check(Game.buy_item(id) and Game.doubloons == 0, "purchase charges the exact upgrade price: " + id)
		Game.set_item_on(id, false)
		check(not Game.item_active(id), "Armory can disable " + id)
		Game.set_item_on(id, true)
		check(Game.item_active(id), "Armory can equip " + id)


## Each place has its own music, the menu its own theme, and homes are dressed without changing the way through.
func _music_and_polish() -> void:
	for set_name: String in Sfx.MUSIC_SETS:
		for stem: String in Sfx.MUSIC_SETS[set_name]:
			check(stem == "" or ResourceLoader.exists("res://assets/music/%s.ogg" % stem), "the %s music has its %s stem" % [set_name, stem])
	var was := Sfx.music_set
	Sfx.ambient(true)
	Sfx.use_music("fort")
	check(Sfx.music_set == "fort" and Sfx.music_is_playing() and (Sfx._music[0].stream as AudioStreamOggVorbis).resource_path.ends_with("fort_night.ogg"), "the Fort plays its own three stems")
	check(Sfx._music.all(func(p: AudioStreamPlayer) -> bool: return p.stream and (p.stream as AudioStreamOggVorbis).loop), "and all of them loop")
	Sfx.use_music("menu")
	check(Sfx._music[0].stream != null and Sfx._music[1].stream == null and Sfx._music[2].stream == null and Sfx.music_is_playing(), "the menu has one theme of its own")
	Sfx.use_music("nowhere")
	check(Sfx.music_set == "menu", "an unknown place keeps what is playing")
	var lengths: Array = []
	for stem: String in ["mists_night", "mists_hunted", "mists_dawn"]:
		lengths.append(snappedf((load("res://assets/music/%s.ogg" % stem) as AudioStream).get_length(), 0.01))
	check(lengths[0] == lengths[1] and lengths[1] == lengths[2], "the Mists stems are the same length, so they stay in step: %s" % str(lengths))
	Sfx.use_music(was)
	# Shelves keep clear of doors and windows, and of the corners.
	var gap := MapBuilder._longest_gap(8.0, [{"at": -1.0, "width": 2.2}, {"at": 2.6, "width": 1.1}])
	check(is_equal_approx(gap.x, 0.45) and is_equal_approx(gap.y, 1.7), "the longest bare stretch of an 8 m wall with a door and a window: %s" % str(gap))
	check(MapBuilder._longest_gap(6.0, []).is_equal_approx(Vector2(-2.45, 2.45)), "a bare wall keeps 55 cm from each corner")
	# A level gained shows a ring and motes, and an ability its class's colour.
	var rings_before := w._rings.filter(func(r: Dictionary) -> bool: return float(r["left"]) > 0.0).size()
	p.add_xp(p.xp_needed())
	check(w._rise != null and w._rise.emitting and w._rings.filter(func(r: Dictionary) -> bool: return float(r["left"]) > 0.0).size() > rings_before, "a level gained sends a ring and rising motes")



## What a phone really sends of a held finger, through the HUD's own door (LL-153): Godot 4.8 on an iPhone says "down"
## a second time once a finger has been down half a second, and a release can be lost or come for another finger.
func _test_held_fingers(hud: Hud, p: Player) -> void:
	var view := [p.yaw, p.pitch, p._sway]
	var tell := func(finger: int, at: Vector2, down: bool, long := false, canceled := false) -> void:
		var e := InputEventScreenTouch.new()
		e.index = finger
		e.position = at
		e.pressed = down
		e.long_press = long
		e.canceled = canceled
		hud._input(e)
	var slide := func(finger: int, at: Vector2, by: Vector2) -> void:
		var e := InputEventScreenDrag.new()
		e.index = finger
		e.position = at
		e.relative = by
		hud._input(e)
	var stick := Vector2(200, 520)
	var fire: Vector2 = hud._buttons["fire"]["pos"]
	var off := fire + Vector2(-190, -230)
	hud.visible = true
	hud.release_all()
	tell.call(0, stick, true)
	slide.call(0, stick + Vector2(0, -60), Vector2(0, -60))
	tell.call(0, stick + Vector2(0, -60), true, true)
	check(p.input_move.y < -0.3, "a thumb resting on the stick keeps you walking when the phone announces a long press")
	slide.call(0, stick + Vector2(60, 0), Vector2(60, 60))
	check(p.input_move.x > 0.3, "and still steers")
	tell.call(0, stick, false)
	check(p.input_move == Vector2.ZERO and hud._joy_finger < 0 and hud._fingers.is_empty(), "lifted after a long press, it stops you")
	tell.call(1, fire, true)
	slide.call(1, off, off - fire)
	tell.call(1, off, true, true)
	check(p.input_fire, "a thumb that aims away from ATTACK goes on attacking through a long press")
	tell.call(1, off, false)
	check(not p.input_fire and hud._fingers.is_empty(), "and lifting it stops the attack")
	tell.call(2, hud._buttons["jump"]["pos"], true)
	p.input_jump = false
	tell.call(2, hud._buttons["jump"]["pos"], true, true)
	check(not p.input_jump, "a button held down acts once")
	tell.call(2, hud._buttons["jump"]["pos"], false)
	# A release that never came: the same finger landing elsewhere lets go of what it held.
	tell.call(0, stick, true)
	slide.call(0, stick + Vector2(0, -60), Vector2(0, -60))
	tell.call(0, fire, true)
	check(p.input_move == Vector2.ZERO and hud._joy_finger < 0 and p.input_fire, "a finger that comes down again lets go of the stick it held")
	tell.call(0, fire, false)
	check(not p.input_fire, "and is lifted as what it is now")
	# The phone takes the touches away (a call, Control Centre): it numbers what is left anew, so all are let go.
	tell.call(0, stick, true)
	slide.call(0, stick + Vector2(0, -60), Vector2(0, -60))
	tell.call(1, fire, true)
	tell.call(1, fire, false, false, true)
	check(p.input_move == Vector2.ZERO and not p.input_fire and hud._fingers.is_empty(), "when the phone cancels a touch, every finger is let go")
	tell.call(0, stick, true)
	slide.call(0, stick + Vector2(0, -60), Vector2(0, -60))
	tell.call(1, fire, true)
	hud.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(p.input_move == Vector2.ZERO and not p.input_fire and hud._fingers.is_empty(), "leaving the game lets go of everything")
	p.input_jump = false
	p.yaw = view[0]
	p.pitch = view[1]
	p._sway = view[2]
	p.rotation.y = p.yaw
	p.head.rotation.x = p.pitch
	# The card of the map closes at a tap on it, and not at a thumb that slides off it.
	var was := [hud.brief_card, hud._brief_until]
	hud.brief_card = Rect2(400, 80, 500, 160)
	hud._brief_until = p.world.now + 9.0
	hud._touch_down(5, Vector2(600, 150))
	hud._touch_up(5, false, Vector2(900, 500))
	check(hud._brief_until > p.world.now + 8.0, "a finger lifted elsewhere leaves the map's card open")
	hud._touch_down(5, Vector2(600, 150))
	hud._touch_up(5, false, Vector2(604, 152))
	check(hud._brief_until <= p.world.now + MapBrief.QUICK, "a tap closes the map's card")
	hud.brief_card = was[0]
	hud._brief_until = was[1]


func _after_0212() -> void:
	# Late packets are dropped, not queued: each stream counts, and only newer counts are used.
	Net.leave()
	check(Net.fresh(["pose", 7], 10) and not Net.fresh(["pose", 7], 9) and not Net.fresh(["pose", 7], 10), "an older or repeated pose is ignored")
	check(Net.fresh(["pose", 7], 11) and Net.fresh(["pose", 8], 0), "a newer one, or another sender's, is used")
	check(Net.fresh(["snapshot"], 65535) and Net.fresh(["snapshot"], 65535, true) and Net.fresh(["snapshot"], 2), "parts of one snapshot all count, and counts wrap past 65535")
	check(not Net.fresh(["snapshot"], 65000, true), "a snapshot from before the wrap is still old")
	check(Net.next_seq("clock") == 0 and Net.next_seq("clock") == 1, "each stream counts on its own")
	Net.leave()
	check(Net.next_seq("clock") == 0, "and starts again with a new game")
	check(Net.SNAPSHOT_CHUNK * 12 + 64 < 1170, "a snapshot part fits one Epic packet with room for its header")
	check(Hud.toast_detail("The Pack!") == "" and Hud.toast_detail("Changed!\nFaster for 6 s") == "Faster for 6 s", "a one-line toast has no second line (it once drew its words twice)")
	# The drop button: up top, away from the fighting thumb, and it needs a held press.
	var hud := Hud.new()
	add_child(hud)
	hud.player = p
	hud.size = Vector2(1280, 720)
	hud._layout()
	var drop: Vector2 = hud._buttons["drop"]["pos"]
	check(drop.y < 100.0 and drop.distance_to(hud._buttons["fire"]["pos"]) > 300.0 and drop.distance_to(hud._buttons["switch"]["pos"]) > 250.0, "the drop button sits in the top row, far from Attack and Switch")
	p.set_physics_process(false)
	p.slots = ["mace", "sword"]
	p.current = 1
	p._equip()
	# Messages keep off the minimap and the panels in the corners, on every shape of screen (DEC-041).
	for shape: Vector2 in [Vector2(1280, 720), Vector2(1600, 720), Vector2(960, 720)]:
		hud.size = shape
		hud._layout()
		var covered := 0
		for top in range(60, 420, 20):
			for tall: int in [30, 90, 160]:
				var wide := hud.room(top, top + tall)
				var spot := Rect2(shape.x * 0.5 - wide * 0.5, top, wide, tall)
				if wide > 220.0 and hud.taken().any(func(r: Rect2) -> bool: return r.intersects(spot)): covered += 1
		check(covered == 0 and hud.room(300.0, 340.0) >= 320.0, "no message covers the minimap at %d by %d (%d)" % [int(shape.x), int(shape.y), covered])
		hud._others = Rect2(14.0, 114.0, 300.0, 144.0)
		check(shape.x * 0.5 - hud.room(150.0, 220.0) * 0.5 >= 314.0 or hud.room(150.0, 220.0) <= 220.0, "nor the list of who else is playing")
		hud._others = Rect2()
		var mini := Rect2(hud.minimap.position, hud.minimap.size)
		check(not mini.has_point(hud.clear(mini.get_center())), "nor does a mark pinned to a place")
	hud.size = Vector2(1280, 720)
	hud._layout()
	var can_drop := p.can_drop_weapon()
	hud._touch_down(5, drop)
	hud._process(0.2)
	check(p.slots[1] == "sword", "a short press does not drop the weapon")
	hud._process(0.4)
	check(not can_drop or p.slots[1] == null, "holding it half a second does")
	hud._touch_up(5)
	# Menus, the minimap and the toggles act when the finger lifts on them, not when it lands (Mario,
	# 14 Dec 2026); one that slides off looks around instead and opens nothing.
	var asked := {"pause": 0, "map": 0}
	hud.pause_requested.connect(func() -> void: asked["pause"] += 1)
	hud.map_requested.connect(func() -> void: asked["map"] += 1)
	var pause: Vector2 = hud._buttons["pause"]["pos"]
	var view := [p.yaw, p.pitch, p._sway] # (the slide below looks around: put the view back after, LL-053)
	hud._touch_down(6, pause)
	check(asked["pause"] == 0, "touching Pause does nothing yet")
	hud._touch_up(6, false, pause + Vector2(4, 3))
	check(asked["pause"] == 1, "lifting the finger on it pauses")
	hud._touch_down(6, pause)
	var slide := InputEventScreenDrag.new()
	slide.index = 6
	slide.position = pause + Vector2(-220, 90)
	slide.relative = Vector2(-220, 90)
	hud._touch_drag(slide)
	hud._touch_up(6, false, slide.position)
	check(asked["pause"] == 1 and not hud._fingers.has(6) and p.yaw != view[0], "sliding off it and lifting there does not, and the finger looked around")
	p.yaw = view[0]
	p.pitch = view[1]
	p._sway = view[2]
	p.rotation.y = p.yaw
	p.head.rotation.x = p.pitch
	hud._touch_down(6, pause)
	hud._touch_up(6, true, pause)
	check(asked["pause"] == 1, "nor does a touch the phone cancels")
	var mini := Rect2(hud.minimap.position, hud.minimap.size)
	hud.minimap.visible = true
	hud._touch_down(7, mini.get_center())
	check(asked["map"] == 0, "touching the minimap does not open the map yet")
	hud._touch_up(7, false, mini.get_center())
	check(asked["map"] == 1, "lifting the finger on it does")
	_test_held_fingers(hud, p)
	hud.queue_free()
	for item: Pickup in w.pickups.duplicate(): w.remove_pickup(item)
	# Each player's health and countdown, for the list in a game together.
	var state := Net.player_state(Net.my_id())
	check(state.has("hp") and state.has("down") and state.has("back_in"), "the player list knows your health and state")
	var info := {"name": "Ally", "class": "ranger", "team": 0}
	var other := Avatar.new(w, 4242, info)
	w.add_child(other)
	Net._avatars[4242] = other
	other.hp_fraction = 0.4
	check(is_equal_approx(float(Net.player_state(4242)["hp"]), 0.4) and not Net.player_state(4242)["down"], "and another player's health")
	other.set_fallen(true)
	other.down_since = w.now - 5.0
	var back: float = Net.player_state(4242)["back_in"]
	check(Net.player_state(4242)["down"] and back > 14.0 and back <= 15.0, "and when they are down, how long until they are back (%.1f)" % back)
	Net._avatars.erase(4242)
	other.queue_free()
	await frames(1)

func _ui_initialization() -> void:
	for item: Pickup in w.pickups.duplicate():
		if item.kind == Pickup.Kind.WEAPON: w.remove_pickup(item)
	w.spawn_pickup_at(p.position + Vector3.RIGHT, Pickup.Kind.WEAPON, "sword")
	var loose_weapon: Pickup = w.pickups.back()
	check(w.nearest_weapon_pickup(p.position, 100.0) == loose_weapon, "Clever search finds a nearby reachable weapon on maps without portals")
	w.remove_pickup(loose_weapon)
	var insets := UiTheme.safe_insets(Vector2i(1920, 1080), Rect2i(160, 20, 1680, 1020), Vector2(1280, 720), 24, 16)
	check(insets[0] >= 127 and insets[1] >= 74 and insets[2] >= 30 and insets[3] >= 43, "safe-area conversion protects all four edges in viewport units")
	var flipped := UiTheme.safe_insets(Vector2i(1920, 1080), Rect2i(80, 20, 1680, 1020), Vector2(1280, 720), 24, 16)
	check(flipped[1] > flipped[0], "rotating the notch to the opposite side swaps the protected horizontal inset")
	var margin := MarginContainer.new()
	UiTheme.fit_safe_area(margin, 32, 18)
	add_child(margin)
	await frames(2)
	check(margin.get_theme_constant("margin_left") >= 32 and margin.get_theme_constant("margin_top") >= 18, "safe-area margins bind after entering the tree")
	margin.queue_free()
	var avatar := Avatar.new(w, 7654, {"class": "infantry", "name": "Test"})
	w.add_child(avatar)
	avatar.apply_pose(p.position, 0, 0, Vector3.ZERO, 1, 0, 17, "sword", 1)
	check(avatar._attack_left <= 0, "first pose seeds the attack counter without playing a phantom swing")
	avatar.apply_pose(p.position, 0, 0, Vector3.ZERO, 1, 0, 18, "sword", 1)
	check(avatar._attack_left > 0, "subsequent attack counter changes still animate")
	avatar._flash = 0.1
	avatar._set_flash(true)
	avatar._ice_left = 1.0
	avatar._show_ice(true)
	avatar._flash = 0.0
	avatar._set_flash(false)
	var ice_preserved := true
	for part: MeshInstance3D in avatar._visual.find_children("*", "MeshInstance3D", true, false):
		if part.material_override != Avatar._ice_look(): ice_preserved = false
	check(ice_preserved, "ending a hit flash preserves a still-active freeze visual")
	avatar.set_fallen(true)
	avatar.set_fallen(false)
	var restored := true
	for part: MeshInstance3D in avatar._visual.find_children("*", "MeshInstance3D", true, false):
		if part.has_meta("status_base") and part.material_override != part.get_meta("status_base"): restored = false
	check(restored, "death and respawn restore base materials after overlapping status visuals")
	avatar.queue_free()
	var sample := "[literal] Poisoned, heal 5, take 30% less damage and move faster."
	var parts := EffectText.spans(sample)
	check(parts.map(func(span: Dictionary) -> String: return span["text"]).reduce(func(a: String, b: String) -> String: return a + b, "") == sample, "effect spans preserve literal text")
	check(parts.map(func(span: Dictionary) -> String: return span["effect"]).filter(func(kind: String) -> bool: return kind != "") == ["poison", "heal", "defence", "speed"], "effect spans identify four different effects")
	var formatted := EffectText.label(sample, UiTheme.FS_BODY)
	check(formatted.get_parsed_text() == sample, "description displays literal brackets, without interpreting markup")
	formatted.free()
	check(EffectText.spans("Mist Storms in 20 s. Leave the outer islands.")[0]["effect"] == "danger", "map warnings use the same effect palette")
	for effect: Array in [[PowerDefs.food_description("honey"), ["heal", "speed"]], [PowerDefs.ALL["fire_arrows"]["desc"], ["burn"]], [PowerDefs.ALL["bounce_arrows"]["desc"], ["control"]], [PowerDefs.FLASK_GIFTS[2]["effect"], ["defence"]]]:
		var colored := EffectText.spans(effect[0]).map(func(span: Dictionary) -> String: return span["effect"])
		check(effect[1].all(func(kind: String) -> bool: return kind in colored), "pickup detail uses the shared palette: %s" % effect[0])

	for entry: Dictionary in StatusCatalog.TIMED:
		for glyph: String in entry["icon"].split("+"):
			check(Icons.exists(glyph), "status glyph exists: " + glyph)
		if entry.get("chip", false):
			continue # (shown under the clock instead: Hud.hiding_chip)
		p.set(entry["field"], 2.5)
		p.is_iced = true
		var duration := -1.0 if entry.get("no_timer", false) else 2.5
		var effect_color := StatusCatalog.color(entry, ClassDefs.color(p.class_id))
		check(p.status_effects().any(func(effect: Dictionary) -> bool:
			return effect["icon"] == entry["icon"] and effect["color"] == effect_color and is_equal_approx(effect["left"], duration)),
			"status shows the correct icon, colour and countdown: " + entry["name"])
		p.set(entry["field"], 0.0)
	p.is_iced = false
	p.frozen_left = 2.5
	check(Icons.exists(StatusCatalog.STUNNED["icon"]) and p.status_effects().any(func(effect: Dictionary) -> bool:
		return effect["icon"] == StatusCatalog.STUNNED["icon"] and effect["color"] == EffectText.COLORS["control"]),
		"a stun uses the impact icon and control colour")
	p.frozen_left = 0.0
	p._buffs["test_exposure"] = {"stat": "damage_taken", "val": 0.15, "left": 2.5, "stacks": 1}
	p._buffs["test_guard"] = {"stat": "damage_taken", "val": -0.15, "left": 2.5, "stacks": 1}
	var effects := p.status_effects()
	check(effects.any(func(effect: Dictionary) -> bool: return effect["icon"] == "shield+skull" and effect["color"] == EffectText.COLORS["danger"]), "increased damage taken is a debuff")
	check(effects.any(func(effect: Dictionary) -> bool: return effect["icon"] == "shield+up" and effect["color"] == EffectText.COLORS["defence"]), "reduced damage taken is a defence buff")
	p._buffs.erase("test_exposure")
	p._buffs.erase("test_guard")
	w._warmed_quality = -1
	await w.warm_up()
	var clear := true
	for puddle: MeshInstance3D in w._puddles:
		if puddle.visible: clear = false
	for gore: CPUParticles3D in w._gore:
		if gore.visible or gore.emitting: clear = false
	check(clear, "warm-up leaves no visible puddles or phantom blood")

func _codex_and_concealment() -> void:
	var was := p.class_id
	p.class_id = "magician"
	for id: String in WeaponDefs.ALL:
		var one_handed_melee: bool = WeaponDefs.ALL[id]["kind"] == WeaponDefs.Kind.MELEE and not WeaponDefs.is_two_handed(id) and id != "bo" and WeaponDefs.ALL[id].get("only", "") == "" and WeaponDefs.ALL[id].get("spec", "") == ""
		check(p.can_use(id) == (id == "staff" or one_handed_melee), "Magician accepts its Staff and one-handed melee weapons only: " + id)
	p.class_id = was
	p.invis_left = 4.0
	p.input_fire = false
	p._handle_fire()
	check(p.invis_left == 4.0, "not attacking preserves invisibility")
	p._cooldown = 0.0
	p.input_fire = true
	p._handle_fire()
	check(p.invis_left == 0.0, "an actual attack breaks invisibility")
	p.input_fire = false
	check(CodexPanel.enemy_group("normal") < CodexPanel.enemy_group("hero_infantry") and CodexPanel.enemy_group("hero_infantry") < CodexPanel.enemy_group("veil_regent"), "Codex separates common enemies, fallen heroes and bosses")
	check(not "doubloons" in CodexPanel.acquisition("monk"), "Codex acquisition omits store prices")
	var shot := Projectile.new(w)
	w.add_child(shot)
	shot.launch(Projectile.Kind.ARROW, w._arrow_mesh, Vector3(0, 5, 0), Vector3.FORWARD, 0, 20, 1, 0, true)
	check(not shot._flame.visible and shot._arrow_aura.visible, "fire arrows use a narrow 3D tip, never the fireball sprite")
	shot.launch(Projectile.Kind.FIREBALL, w._fireball_mesh, Vector3(0, 5, 0), Vector3.FORWARD, 0, 20, 1)
	check(shot._flame.visible and not shot._arrow_aura.visible, "pooled fireballs reset the arrow effect")
	shot.queue_free()


## 0.22 step 1: Two-Handed weapons, the Greatsword, the Mesenlla weapons, tags and the 3 s reveal.
func _beyond_weapons() -> void:
	for id: String in ["bell_hammer", "pitchfork", "scythe", "greatsword", "battleaxe"]:
		check(WeaponDefs.category(id) == "two_handed", "%s is a Two-Handed weapon" % id)
	check(WeaponDefs.category("sword") == "melee" and WeaponDefs.category("chakram") == "ranged" and WeaponDefs.category("lance") == "exclusive" and WeaponDefs.category("bo") == "exclusive", "the other groups")
	var expect := {"infantry": ["melee", "two_handed", "ranged"], "ranger": ["melee", "ranged"], "heavy": ["melee"], "chivalry": ["melee", "two_handed", "exclusive"],
		"magician": ["melee", "exclusive"], "revenant": ["exclusive"], "monk": ["melee", "two_handed", "ranged", "exclusive"], "adept": ["melee", "two_handed"],
		"plague_doctor": ["melee", "ranged", "exclusive"], "artificer": ["melee", "two_handed", "ranged"], "commander": ["melee", "two_handed", "ranged", "exclusive"]}
	for id: String in expect:
		check(ClassDefs.weapon_categories(id) == Array(expect[id], TYPE_STRING, "", null), "%s wields %s (got %s)" % [id, str(expect[id]), str(ClassDefs.weapon_categories(id))])
	var cls := p.class_id
	for id: String in ["infantry", "chivalry", "monk", "adept", "artificer", "commander"]:
		p.setup_class(id)
		check(p.can_use("greatsword") and p.can_use("scythe"), "%s can wield Two-Handed weapons" % id)
	for id: String in ["ranger", "heavy", "plague_doctor"]:
		p.setup_class(id)
		check(not p.can_use("greatsword") and not p.can_use("bell_hammer") and p.can_use("sword"), "%s cannot, and keeps its one-handed melee" % id)
	p.setup_class("ranger")
	check(p.can_use("chakram") and p.can_use("bow"), "ranged rules are unchanged")
	p.setup_class("magician")
	check(not p.can_use("greatsword") and not p.can_use("bow") and p.can_use("staff") and p.can_use("sword"), "the Magician holds its Staff and one-handed melee weapons, nothing two-handed or ranged")
	# Where they are found.
	check(SpawnRules.allows(WeaponDefs.ALL["greatsword"], "village") and SpawnRules.allows(WeaponDefs.ALL["greatsword"], "mists") and SpawnRules.allows(WeaponDefs.ALL["greatsword"], "mesenlla"), "the Greatsword lies on every map")
	for id: String in ["battleaxe", "chakram"]:
		check(not SpawnRules.allows(WeaponDefs.ALL[id], "village") and SpawnRules.allows(WeaponDefs.ALL[id], "mesenlla") and SpawnRules.allows(WeaponDefs.ALL[id], "bastion"), "%s only beyond the Mists" % id)
		check(SpawnRules.names(WeaponDefs.ALL[id]) == "Mesenlla", "%s's badge says Mesenlla" % id)
	for id: String in ["greatsword", "battleaxe", "chakram"]:
		check(WeaponDefs.mesh(id) != null and ResourceLoader.exists("res://assets/icons/%s.png" % Icons.weapon(id)) and Icons.weapon(id) == id, "%s has its own model and icon" % id)
	for sound: String in ["heavy_swing", "cleave", "chakram_throw", "chakram_hit"]:
		check(ResourceLoader.exists("res://assets/sounds/%s.ogg" % sound) and Sfx.NAMES.has(sound), "%s sound" % sound)
	# The Battleaxe: every third blow in a row cleaves for double.
	p.setup_class("infantry")
	p.slots = ["battleaxe", null]
	p.current = 0
	p._equip()
	p.global_position = Vector3(0, w.ground_at(Vector3(0, 0, 36)), 36)
	p.rotation = Vector3.ZERO
	p.camera.rotation = Vector3.ZERO
	w.spawn_zombie("normal", p.global_position + Vector3(0, 0, -1.6))
	var z: Zombie = w.zombies.back()
	z.set_physics_process(false)
	var losses: Array[float] = []
	for i in 3:
		z.hp = 5000.0
		z.max_hp = 5000.0
		z.position = p.global_position + Vector3(0, 0, -1.6)
		p._do_melee_hit()
		losses.append(5000.0 - z.hp)
	check(losses[0] > 0.0 and is_equal_approx(losses[0], losses[1]) and absf(losses[2] - losses[0] * 2.0) < 1.0, "blows 1 and 2 are equal, the third does double (%s)" % str(losses))
	z.release()
	# The Rift Chakram ricochets.
	p.slots = ["chakram", null]
	p._equip()
	var row: Array[Zombie] = []
	for i in 4:
		w.spawn_zombie("normal", p.global_position + Vector3(i * 3.0 * (1 if i % 2 else -1) * 0.5, 0, -9.0 - i * 2.0))
		var zz: Zombie = w.zombies.back()
		zz.set_physics_process(false)
		zz.hp = 500.0
		row.append(zz)
	p._fire_arrow(p.weapon_def())
	var shot: Projectile = w._projectiles.filter(func(q: Projectile) -> bool: return q.active and q.spins).back()
	check(shot != null and shot.bounces >= 3, "a thrown chakram carries three ricochets")
	for i in 120:
		await get_tree().physics_frame
	var struck := row.filter(func(zz: Zombie) -> bool: return zz.hp < 500.0).size()
	check(struck >= 3, "and strikes several enemies in turn (%d)" % struck)
	for zz in row: zz.release()
	# The Rift Chakram's own throws: 20 with each one picked up, up to 40, one spent with each throw.
	p.slots = ["sword", null]
	p.current = 0
	p.own_ammo.clear()
	p._equip()
	var arrows_before := p.arrows
	for item: Pickup in w.pickups.duplicate(): w.remove_pickup(item)
	var fresh := w.spawn_pickup_at(p.global_position + Vector3(0.6, 0, 0), Pickup.Kind.WEAPON, "chakram")
	check(fresh.throws() == 20, "a Rift Chakram found lying about brings 20 throws")
	w._scan_pickups_for(p)
	check(p.carries("chakram") and p.ammo_of("chakram") == 20 and p.arrows == arrows_before, "picked up, it gives 20 throws and no arrows")
	w.spawn_pickup_at(p.global_position + Vector3(0.6, 0, 0), Pickup.Kind.WEAPON, "chakram")
	w._scan_pickups_for(p)
	check(p.ammo_of("chakram") == 40, "a second one adds 20 more (%d)" % p.ammo_of("chakram"))
	var third := w.spawn_pickup_at(p.global_position + Vector3(0.6, 0, 0), Pickup.Kind.WEAPON, "chakram")
	w._scan_pickups_for(p)
	check(p.ammo_of("chakram") == 40 and is_instance_valid(third) and w.pickups.has(third), "40 is the most: a third one stays on the ground")
	w.remove_pickup(third)
	p.current = p.slots.find("chakram")
	p._equip()
	p._cooldown = 0.0
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	check(p.ammo_of("chakram") == 39 and p.arrows == arrows_before, "a throw spends one throw and no arrows")
	# The last throw: the Rift Chakram is gone, its slot empty, the other weapon in hand.
	p.own_ammo["chakram"] = 1
	var held_with: Variant = p.slots[1 - p.current]
	var chakram_slot := p.current
	p._cooldown = 0.0
	var before_last := w._projectiles.filter(func(q: Projectile) -> bool: return q.active and q.spins).size()
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	check(w._projectiles.filter(func(q: Projectile) -> bool: return q.active and q.spins).size() == before_last + 1, "the last throw still flies")
	check(not p.carries("chakram") and p.slots[chakram_slot] == null and not p.own_ammo.has("chakram") and p.weapon_id() == str(held_with), "and then the Rift Chakram is gone: its slot is empty and the %s is in hand (%s)" % [str(held_with), str(p.slots)])
	check(p.has_empty_slot() and not w.pickups.any(func(q: Pickup) -> bool: return q.weapon_id == "chakram"), "nothing is left on the ground, and the empty slot takes the next weapon")
	# Held with none left (it should not happen), it still will not throw.
	p.slots[chakram_slot] = "chakram"
	p.current = chakram_slot
	p._equip()
	p.own_ammo["chakram"] = 0
	p._cooldown = 0.0
	var thrown := w._projectiles.filter(func(q: Projectile) -> bool: return q.active and q.spins).size()
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	check(w._projectiles.filter(func(q: Projectile) -> bool: return q.active and q.spins).size() == thrown and p.toast == "No throws left", "with none left it cannot be thrown")
	# Put down, it keeps what it had: picking it up again gives nothing new.
	p.own_ammo["chakram"] = 7
	p.slots = ["chakram", "sword"]
	p.current = 0
	p._equip()
	p.drop_current_weapon()
	check(not p.carries("chakram") and p.ammo_of("chakram") == 0, "dropped, its throws go with it")
	var put_down: Pickup = w.pickups.filter(func(q: Pickup) -> bool: return q.weapon_id == "chakram").back()
	check(put_down.throws() == 7, "the Rift Chakram on the ground keeps its 7 throws (%d)" % put_down.throws())
	p.shun_weapon = ""
	p.global_position = put_down.global_position
	w._scan_pickups_for(p)
	check(p.carries("chakram") and p.ammo_of("chakram") == 7, "taken back, it has the same 7 (%d)" % p.ammo_of("chakram"))
	p.slots = ["sword", null]
	p.current = 0
	p.own_ammo.clear()
	p._equip()
	# Invisibility, then three seconds before the next.
	p.invis_left = 2.0
	check(p.invis_left > 0.0 and p.can_vanish(), "invisible")
	p.invis_left = 4.0
	check(is_equal_approx(p.invis_left, 4.0), "a running invisibility can be lengthened")
	p.invis_left = 0.0
	check(is_equal_approx(p.invis_lockout, Player.INVIS_LOCKOUT) and not p.can_vanish(), "coming out of it starts the 3 s reveal")
	p._act({"do": "invis", "secs": 5.0}, {})
	check(p.invis_left == 0.0, "nothing hides you during it")
	check(p.status_effects().any(func(e: Dictionary) -> bool: return e["icon"] == "eye+clock"), "the reveal shows on the effects row")
	p._tick_ability_timers(1.6)
	p._tick_ability_timers(1.5)
	p._act({"do": "invis", "secs": 5.0}, {})
	check(p.invis_left > 4.0, "after 3 s it works again")
	p.invis_left = 0.0
	p.invis_lockout = 0.0
	p.setup_class(cls)
	# Weapon groups read the same on the class screen, the Armory and the Codex.
	var m := Main.new()
	add_child(m)
	await frames(2)
	var owned_classes := Game.unlocked.duplicate()
	for id: String in ["magician", "tidecaller", "ascendant"]:
		Game.unlocked[id] = true
	for id: String in ["infantry", "magician", "tidecaller", "ascendant"]:
		var want := ClassDefs.weapon_categories(id).map(func(c: String) -> String: return WeaponDefs.CATEGORY_NAMES[c])
		m.show_class_picker(Game.Mode.NIGHT)
		m._fill_class_detail(m.panel.get_meta("detail"), id, Game.Mode.NIGHT)
		check(_tag_texts(m.panel) == want, "class screen tags for %s: %s" % [id, str(_tag_texts(m.panel))])
		check(m.panel.find_children("*", "RichTextLabel", true, false).any(func(l: RichTextLabel) -> bool:
			return l.get_parsed_text() == ClassPresentation.description(id)), "class screen renders the full profile for " + id)
		check(m.panel.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == ClassPresentation.stats_line(id)), "class screen stat line for %s" % id)
		m.show_armory(id)
		m._fill_armory(m.panel.get_meta("detail"), id)
		check(_tag_texts(m.panel) == want, "Armory tags for %s" % id)
		check(m.panel.find_children("*", "RichTextLabel", true, false).any(func(l: RichTextLabel) -> bool:
			return l.get_parsed_text() == ClassPresentation.description(id)), "Armory uses the same class profile for " + id)
		check(m.panel.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with(ClassPresentation.stats_line(id))), "Armory stat line for %s" % id)
		for spec: Dictionary in AbilityData.tree(id)["specs"]:
			var emblem: String = spec["entry"]["icon"]
			var icons := m.panel.find_children("*", "IconView", true, false)
			check(icons.filter(func(i: IconView) -> bool: return i.icon == emblem).size() == 1 and Icons.exists(emblem),
				"the Armory shows exactly one emblem for " + str(spec["name"]))
	Game.unlocked = owned_classes
	var codex := CodexPanel.new()
	add_child(codex)
	codex._list = VBoxContainer.new()
	codex.add_child(codex._list)
	codex._classes()
	var codex_tags := codex._list.find_children("WeaponTags", "HFlowContainer", true, false)
	var listed := ClassDefs.ALL.keys().filter(func(id: String) -> bool: return not ClassDefs.disabled(id))
	check(codex_tags.size() == listed.size(), "every enabled class in the Codex has weapon tags")
	check(not codex._list.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Harpooner"), "the disabled Harpooner is absent from the Codex")
	codex._list.queue_free()
	codex._list = VBoxContainer.new()
	codex.add_child(codex._list)
	codex._weapons()
	var texts := codex._list.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(texts.has("Two-Handed") and texts.has("Map Exclusive · Mesenlla") and texts.has("Greatsword"), "the Codex weapons show their group and the Mesenlla badge")
	codex.queue_free()
	m.queue_free()
	await frames(2)


func _tag_texts(root: Node) -> Array:
	var rows := root.find_children("WeaponTags", "HFlowContainer", true, false)
	if rows.is_empty():
		return []
	return (rows[0] as Node).find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


## Play Together, the multiplayer HUD, the Store's Cosmetics, the Bandit's second button and how a night
## opens and ends.
func _together_store_and_dawn() -> void:
	var m := Main.new()
	add_child(m)
	await frames(2)
	# The Store sells only what you do not own; what you buy is named once, then lives in the Armory.
	var saved_items := Game.owned_items.duplicate()
	var saved_off := Game.switched_off.duplicate()
	var saved_doubloons := Game.doubloons
	Game.owned_items.erase("stag_steed")
	check(ShopDefs.SECTIONS.has("cosmetics") and ShopDefs.in_section("cosmetics") == Array(["stag_steed"], TYPE_STRING, "", null), "the Store has a Cosmetics tab, with the White Stag in it")
	check(int(ShopDefs.ITEMS["stag_steed"]["price"]) == 400 and ShopDefs.whose("stag_steed") == "Chivalry, every path", "the White Stag costs 400 Doubloons and is for every Chivalry path")
	m.show_store("", -1, "cosmetics")
	await frames(2)
	var list: VBoxContainer = m.panel.get_meta("list")
	check(list.get_child_count() == 1 and m.panel.find_child("NothingLeft", true, false) == null, "with it unbought, the Cosmetics tab lists it")
	# A class you do not own: its Class Upgrades and cosmetics are shown, locked, and cannot be bought.
	var saved_unlocked := Game.unlocked.duplicate()
	Game.unlocked.erase("chivalry")
	Game.doubloons = 400
	check(Game.item_locked("stag_steed") and not Game.buy_item("stag_steed") and Game.doubloons == 400 and not Game.owns_item("stag_steed"), "without the Chivalry class, the White Stag cannot be bought")
	m.show_store("stag_steed", -1, "cosmetics")
	await frames(2)
	var locked_line := m.panel.find_child("ItemLocked", true, false) as Label
	check(locked_line != null and locked_line.text.contains("Chivalry") and locked_line.text.contains(Game.earn_text("chivalry")) and m.panel.find_child("SeeClass", true, false) == null, "the Store says so, and how the class is earned: %s" % (locked_line.text if locked_line else "nothing"))
	check(not (m.panel.find_children("*", "Button", true, false) as Array).any(func(b: Button) -> bool: return b.text == "Buy"), "and offers no Buy button")
	m.show_armory("chivalry")
	await frames(2)
	var armory_says := m.panel.find_child("UnlockRequirement", true, false) as Label
	check(armory_says != null and armory_says.text == Game.earn_text("chivalry") and m.panel.find_child("ToStore", true, false) == null, "the Armory, too, shows the class locked, and how it is earned")
	# A class that is bought: its locked Class Upgrades lead to it in the Store.
	var bought_class := ""
	for item: String in ShopDefs.ITEMS:
		var owner_class := str(ShopDefs.ITEMS[item]["class"])
		if owner_class != "" and ClassDefs.for_sale().has(owner_class) and ClassDefs.ALL[owner_class].get("hidden", false):
			bought_class = owner_class
			break
	var had_bought_class := Game.unlocked.has(bought_class)
	Game.unlocked.erase(bought_class)
	var its_item: String = ShopDefs.for_class(bought_class)[0]
	m.show_store(its_item, -1, str(ShopDefs.ITEMS[its_item]["section"]))
	await frames(2)
	var see_class := m.panel.find_child("SeeClass", true, false) as Button
	check(Game.item_locked(its_item) and see_class != null, "%s, locked, leads to the %s in the Store" % [its_item, bought_class])
	if see_class:
		see_class.pressed.emit()
		await frames(2)
		check(m.panel.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == ClassDefs.ALL[bought_class]["name"]), "which opens that class's page")
	m.show_armory(bought_class)
	await frames(2)
	var locked_page := m.panel.find_child("LockedClass", true, false)
	var requirement := m.panel.find_child("UnlockRequirement", true, false) as Label
	check(locked_page != null and requirement != null and requirement.text == m.armory_unlock_text(bought_class) and requirement.text.contains(str(ClassDefs.price(bought_class))), "in the Armory, a class you don't own is locked and says only how to unlock it: %s" % (requirement.text if requirement else "nothing"))
	check(m.panel.find_children("*", "ModelView", true, false).is_empty() and m.panel.find_child("CosmeticsSection", true, false) == null and not m.panel.find_children("*", "RichTextLabel", true, false).any(func(l: RichTextLabel) -> bool: return l.get_parsed_text() == ClassPresentation.description(bought_class)), "with nothing else of it shown: no model, description, paths or tabs")
	var to_store := m.panel.find_child("ToStore", true, false) as Button
	check(to_store != null, "and, sold in the Store, a button straight to it there")
	if to_store:
		to_store.pressed.emit()
		await frames(2)
		check(m.panel.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == ClassDefs.ALL[bought_class]["name"]) and (m.panel.find_children("*", "Button", true, false) as Array).any(func(b: Button) -> bool: return b.text == "Buy" or b.text.begins_with("Need ")), "which opens the class in the Store, to buy")
	var earned_class := ""
	for c: String in ClassDefs.ALL:
		if ClassDefs.ALL[c].has("earned") and not Game.owns_class(c):
			earned_class = c
			break
	if earned_class != "":
		m.show_armory(earned_class)
		await frames(2)
		var earned_req := m.panel.find_child("UnlockRequirement", true, false) as Label
		check(earned_req != null and earned_req.text == Game.earn_text(earned_class) and m.panel.find_child("ToStore", true, false) == null, "a class earned in play shows how to earn it, with no Store button (%s)" % earned_class)
	if had_bought_class:
		Game.unlocked[bought_class] = true
	Game.unlocked["chivalry"] = true
	check(not Game.item_locked("stag_steed") and not Game.item_locked("mist_reinforcements"), "with the class, it is for sale; a Map Upgrade belongs to no class")
	Game.doubloons = 399
	check(not Game.buy_item("stag_steed"), "399 Doubloons do not buy it")
	Game.doubloons = 400
	check(Game.buy_item("stag_steed") and Game.doubloons == 0, "400 do")
	m.show_store("", -1, "cosmetics", Callable(), "stag_steed")
	await frames(2)
	var bought := m.panel.find_child("JustBought", true, false) as Label
	check(bought != null and bought.text.contains("White Stag") and bought.text.contains("Armory"), "the Store says what was bought and where it went: %s" % (bought.text if bought else "nothing"))
	check(m.panel.find_child("NothingLeft", true, false) != null, "and, the tab now empty, that you own everything in it")
	check(m.panel.find_child("OpenArmory", true, false) != null, "with a way to the Armory")
	m.show_store("", -1, "cosmetics")
	await frames(2)
	check(m.panel.find_child("JustBought", true, false) == null, "the purchase line is shown once, not every time")
	for section: String in ShopDefs.SECTIONS:
		m.show_store("", -1, section)
		await frames(1)
		var names: Array = (m.panel.get_meta("list") as Node).find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		for id: String in ShopDefs.in_section(section):
			if Game.owns_item(id):
				check(not names.has(str(ShopDefs.ITEMS[id]["name"])), "an owned %s is not for sale in %s" % [id, section])
	m.show_armory("chivalry")
	await frames(2)
	check(m.panel.find_child("CosmeticsSection", true, false) == null, "the Armory opens on the paths")
	m.show_armory("chivalry", 1)
	await frames(2)
	var words: Array = m.panel.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(words.has("White Stag") and words.has("Brown Horse"), "its Appearance tab shows Chivalry's looks: the Brown Horse and the White Stag")
	var stage_scene := func() -> String:
		var shown: Array = (m.panel.find_child("LookStage", true, false) as Node).find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is UpgradeShowcase)
		return (shown.back() as UpgradeShowcase).item if not shown.is_empty() else ""
	var caption := m.panel.find_child("StageCaption", true, false) as Label
	check(caption.text == "Wearing: White Stag" and stage_scene.call() == "stag_steed", "its stage shows the look worn, the rider on the stag: %s" % caption.text)
	(m.panel.find_child("Look_default", true, false).find_child("LookButton", true, false) as Button).pressed.emit()
	await frames(2)
	check(not ShopDefs.skin_on("stag_steed") and caption.text == "Wearing: Brown Horse" and stage_scene.call() == "mount_horse", "wearing the Brown Horse takes the stag off and shows the horse")
	(m.panel.find_child("Look_stag_steed", true, false).find_child("TryOn", true, false) as Button).pressed.emit()
	await frames(2)
	check(not ShopDefs.skin_on("stag_steed") and caption.text == "Trying on: White Stag" and stage_scene.call() == "stag_steed", "tapping the stag tries it on without wearing it")
	var stag_button := m.panel.find_child("Look_stag_steed", true, false).find_child("LookButton", true, false) as Button
	check(stag_button.text == "Wear", "and its button offers to wear it")
	stag_button.pressed.emit()
	await frames(2)
	check(ShopDefs.skin_on("stag_steed") and caption.text == "Wearing: White Stag" and stag_button.text == "Worn", "which puts it on")
	# Worn, the stag is what you ride, on your phone and, by the pose, on everyone else's.
	check(ShopDefs.skin_on("stag_steed") and p.skin_bits() == 1, "the White Stag is worn")
	check(Net.POSE_BYTES == 42 and Net.pose_bytes(p)[40] == 1, "and sent in the pose")
	var a := Avatar.new(w, 901, {"name": "Rider", "class": "chivalry", "team": 0})
	w.add_child(a)
	a._riding = true
	a.set_skin(1)
	check(a._stag != null and a._stag.visible and (a._horse == null or not a._horse.visible), "another phone shows a rider on the stag, not the horse")
	a.set_skin(0)
	check(not a._stag.visible and a._horse != null and a._horse.visible, "and the horse when it is not worn")
	a.queue_free()
	Game.set_item_on("stag_steed", false)
	check(p.skin_bits() == 0, "taken off in the Armory, the horse is back")
	# The menu's look for games: Play Together glows for a game to join, red for a match to watch.
	m.show_menu()
	await frames(2)
	var together := m.panel.find_child("PlayTogether", true, false) as Button
	check(together != null and Net._listener != null, "the menu looks on the Wi-Fi for games each time it shows")
	var line_of := func() -> String: return (together.find_child("Line", true, false) as Label).text
	Net.rooms = {"10.0.0.7": {"name": "Ana", "players": 1, "rules": 0, "version_ok": true, "live": false, "watchable": false, "watchers": 0, "map": "village", "seen": 0.0}}
	Net.rooms_changed.emit()
	check(together.get_meta("open", false) and not together.get_meta("live", false) and together.has_meta("glow") and line_of.call() == "A game is open to join.", "a game open to join: it glows: '%s'" % line_of.call())
	Net.rooms["10.0.0.8"] = {"name": "Bo", "players": 2, "rules": 0, "version_ok": true, "live": true, "watchable": true, "watchers": 1, "map": "mists", "seen": 0.0}
	Net.rooms_changed.emit()
	check(together.get_meta("open", false) and together.get_meta("live", false) and line_of.call().contains("watch"), "and a match to watch as well: both glows, one after the other")
	Net.rooms.erase("10.0.0.7")
	Net.rooms_changed.emit()
	check(not together.get_meta("open", false) and together.get_meta("live", false) and line_of.call() == "A match is live: watch it.", "only a match to watch: the red glow")
	Net.rooms["10.0.0.8"]["version_ok"] = false
	Net.rooms_changed.emit()
	check(not together.get_meta("live", false) and not together.has_meta("glow"), "a game this version cannot reach does not count")
	Net.rooms.clear()
	m.show_together(0)
	await frames(2)
	Net.rooms = {"10.0.0.8": {"name": "Bo", "players": 2, "rules": 0, "version_ok": true, "live": true, "watchable": true, "watchers": 1, "map": "mists", "seen": 0.0}}
	Net.rooms_changed.emit()
	await frames(1)
	var watch_rows: Array = m.panel.find_children("WatchRow", "Button", true, false)
	check(watch_rows.size() == 1 and ((watch_rows[0] as Node).find_child("Whose", true, false) as Label).text == "Bo's match" and ((watch_rows[0] as Node).find_child("HowMany", true, false) as Label).text == "1 watching", "Play Together lists the match under its own heading, to watch")
	Net.rooms.clear()
	# The Armory's Map Upgrades: every level written out, and a switch for each one you own.
	Game.owned_items["mist_reinforcements"] = true
	Game.switched_off.erase("mist_reinforcements")
	m.show_armory("maps")
	await frames(2)
	var knob := m.panel.find_child("MapSwitch_mist_reinforcements", true, false) as Button
	check(m.panel.find_child("MapUpgradesRow", true, false) != null and knob != null and (knob.find_child("Switch", true, false) as UiSwitch).on, "the Armory has a Map Upgrades section, with an On switch for Mist Reinforcements")
	var level_lines: Array = m.panel.find_children("*", "RichTextLabel", true, false).filter(func(l: RichTextLabel) -> bool: return l.get_parsed_text().begins_with("Level "))
	check(level_lines.size() == ShopDefs.MAP_LEVELS * ShopDefs.in_section("maps").size(), "it lists all %d levels of each Map Upgrade (%d lines)" % [ShopDefs.MAP_LEVELS, level_lines.size()])
	knob.pressed.emit()
	check(not Game.item_active("mist_reinforcements") and Game.owns_item("mist_reinforcements") and not (knob.find_child("Switch", true, false) as UiSwitch).on and Game.map_upgrades_on().is_empty(), "switched Off there, it stays owned but you do not bring it")
	knob.pressed.emit()
	check(Game.item_active("mist_reinforcements"), "and On again")
	Game.owned_items.erase("mist_reinforcements")
	m.show_armory("maps")
	await frames(2)
	check(m.panel.find_child("MapSwitch_mist_reinforcements", true, false) == null and (m.panel.find_children("*", "Button", true, false) as Array).any(func(b: Button) -> bool: return b.text == "In the Store"), "not owned, it has no switch, only the way to the Store")
	# After buying, the Store's list stays where it was, on what came after the thing bought.
	for c: String in ClassDefs.ALL:
		Game.unlocked[c] = true
	Game.doubloons = 100000
	m.show_store("", -1, "upgrades")
	await frames(2)
	var store_list := (m.panel.get_meta("list") as Control).get_parent() as DragScroll
	store_list.scroll_to(600.0)
	await frames(1)
	var was_at := float(store_list.scroll_vertical)
	check(was_at > 300.0, "the Store's list scrolls (%.0f)" % was_at)
	var on_sale: Array = m.panel.get_meta("store_ids")
	var middle := on_sale.size() / 2
	var buying := str(on_sale[middle])
	check(Game.buy_item(buying), "buying %s" % buying)
	m.show_store("", -1, "upgrades", Callable(), buying)
	await frames(3)
	var after_list := (m.panel.get_meta("list") as Control).get_parent() as DragScroll
	check(absf(float(after_list.scroll_vertical) - was_at) < 2.0, "after buying, the list stays where it was (%.0f, was %.0f)" % [after_list.scroll_vertical, was_at])
	check((m.panel.find_children("*", "Label", true, false) as Array).any(func(l: Label) -> bool: return l.text == ShopDefs.ITEMS[str(on_sale[middle + 1])]["name"] and not after_list.is_ancestor_of(l)), "and the page beside it shows what came next (%s)" % ShopDefs.ITEMS[str(on_sale[middle + 1])]["name"])
	Game.owned_items = saved_items
	Game.switched_off = saved_off
	Game.doubloons = saved_doubloons
	Game.unlocked = saved_unlocked
	# Every Class Upgrade has its own demonstration on the Store's stage: the new six (and the stag) a
	# scene of their own, the others the older demonstrations.
	for id: String in ShopDefs.ITEMS:
		var view := ModelView.new(Vector2(250, 270))
		add_child(view)
		view.show_item(id)
		await frames(3)
		var scenes := view.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is UpgradeShowcase or n is UpgradePreview)
		check(scenes.size() == 1, "%s has a demonstration in the Store" % id)
		if UpgradeShowcase.shows(id):
			var scene := scenes[0] as UpgradeShowcase
			check(scene != null and scene.item == id, "%s plays its own scene" % id)
			for t: float in [0.5, 1.1, 1.6, 2.4, 3.3]:
				scene.clock = t
				scene._process(0.016)
			check(view.turning == (ShopDefs.ITEMS[id]["section"] == "cosmetics"), "%s is shown from its own side" % id if view.turning == false else "%s turns on the stage" % id)
		view.queue_free()
	await frames(1)
	# Play Together: Same Wi-Fi and Online, and no renaming there (Settings has that).
	check(Main.TOGETHER_TABS == ["Same Wi-Fi", "Online"], "Play Together offers Same Wi-Fi and Online only")
	m.show_together(0)
	await frames(2)
	check(m.panel.find_child("Rename", true, false) == null and m.panel.find_child("PlayingAs", true, false) != null, "and shows who you play as, without a way to change it there")
	m.queue_free()
	await frames(2)
	# The Bandit: tougher, Into the Shadows always, the path's ability on a button of its own.
	check(float(ClassDefs.ALL["bandit"]["hp"]) == 110.0, "the Bandit has 110 health")
	var cls := p.class_id
	var was_spec := p.spec_id
	var was_chosen = p.chosen.duplicate()
	var was_level := p.level
	p.spec_id = ""
	p.chosen.clear()
	p.level = 5
	p.setup_class("bandit")
	check(p.has_art() and str(p.art_def().get("name", "")) == "Into the Shadows" and not p.has_path_art(), "before a path, the Bandit has Into the Shadows alone")
	p.points = 10
	for step in Player.CORE_STEPS:
		p.choose_ability(step, 0)
	p.choose_ability(Player.CORE_STEPS, (AbilityData.tree("bandit")["specs"] as Array).map(func(d: Dictionary) -> String: return d["id"]).find("thief"))
	check(p.spec_id == "thief" and str(p.art_def().get("name", "")) == "Into the Shadows" and str(p.path_art_def().get("name", "")) == "Steal", "a Thief keeps Into the Shadows and has Steal beside it")
	var hud := Hud.new()
	add_child(hud)
	hud.player = p
	hud.size = Vector2(1280, 720)
	hud._layout()
	check(hud._button_visible("path_art") and hud._button_visible("art"), "both abilities have a button")
	var b1: Vector2 = hud._buttons["path_art"]["pos"]
	for other: String in hud._buttons:
		if other != "path_art" and not other.begins_with("pull_"): # (a Puppeteer has those in place of a class's)
			var o: Dictionary = hud._buttons[other]
			check(b1.distance_to(o["pos"]) >= float(hud._buttons["path_art"]["r"]) + float(o["r"]), "the second ability button does not cover %s" % other)
	for z: Zombie in w.zombies.duplicate(): z.release()
	check(not AbilityGate.need(p, "path_art").is_empty(), "with no one in reach, Steal's button stays grey and says so")
	w.spawn_zombie("normal", p.global_position + Vector3(0, 0, -2.0))
	var target: Zombie = w.zombies.back()
	check(AbilityGate.need(p, "path_art").is_empty(), "with someone in reach, it lights up")
	target.release()
	hud.queue_free()
	p.spec_id = was_spec
	p.chosen = was_chosen
	p.level = was_level
	p.setup_class(cls)
	# A friend's mending shows on your status row.
	p.hp = p.max_hp() * 0.5
	p.mended_by_friend(4.0)
	check(p.status_effects().any(func(e: Dictionary) -> bool: return e["icon"] == "heart+hand"), "a friend's mending shows as a status")
	p._tick_ability_timers(1.0)
	p.friend_heal_left = maxf(0.0, p.friend_heal_left - 1.0)
	check(not p.status_effects().any(func(e: Dictionary) -> bool: return e["icon"] == "heart+hand"), "and goes once the mending stops")
	# How a night opens, and how it says dawn is near.
	check(w.director.opening_line() == "Survive until the dawn", "the night opens with: Survive until the dawn")
	var was := w.map_id
	w.map_id = "bastion"
	check(w.director.opening_line() == "Defend the Great Portal until the dawn", "the Bastion's: Defend the Great Portal until the dawn")
	for map_id: String in ["mists", "mesenlla", "bastion"]:
		var sound: String = Director.DAWN_SOUNDS[map_id]
		check(Sfx.NAMES.has(sound) and Net.SOUNDS.has(sound) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % sound), "%s has its own sound for dawn coming: %s" % [map_id, sound])
	w.map_id = "mists"
	w.director._bell_timer = 0.0
	var minute := w.director._bell_minute
	w.director._process(0.1)
	check(w.director._bell_minute == minute, "no bell rings outside The Village")
	w.map_id = was
	# Weapons only one map has lie around a little more often.
	check(WeaponDefs.EXCLUSIVE_BOOST > 1.0 and is_equal_approx(WeaponDefs.spawn_weight("battleaxe"), float(WeaponDefs.ALL["battleaxe"]["weight"]) * WeaponDefs.EXCLUSIVE_BOOST) and is_equal_approx(WeaponDefs.spawn_weight("sword"), float(WeaponDefs.ALL["sword"]["weight"])), "a map's own weapons are weighted %.2f times" % WeaponDefs.EXCLUSIVE_BOOST)


## Map Upgrades, the Doubloon code, the weather of each place, the Bandit's kit and the Commander.
func _maps_weather_and_balance() -> void:
	# The Store's Map Upgrades: Mist Reinforcements, for Mist Bastion.
	var d: Dictionary = ShopDefs.ITEMS["mist_reinforcements"]
	check(ShopDefs.SECTIONS.get("maps", "") == "Map Upgrades" and d["section"] == "maps" and int(d["price"]) == 2200 and d["map"] == "bastion", "the Store sells Mist Reinforcements under Map Upgrades, for 2,200")
	check(ShopDefs.whose("mist_reinforcements") == "Mist Bastion, for everyone in the match" and Icons.exists(str(d["icon"])) and UpgradeShowcase.shows("mist_reinforcements"), "it says where it works, and has its icon and its scene")
	var saved_items := Game.owned_items.duplicate()
	Game.owned_items.erase("mist_reinforcements")
	check(not ShopDefs.map_upgrade_on("mist_reinforcements") and Game.map_upgrades_on().is_empty(), "not bought, it is off")
	Game.owned_items["mist_reinforcements"] = true
	check(ShopDefs.map_upgrade_on("mist_reinforcements") and Game.map_upgrades_on() == Array(["mist_reinforcements"], TYPE_STRING, "", null), "bought, it is on for a night alone")
	check(ShopDefs.map_upgrade_level("mist_reinforcements") == 1, "alone, it is Level 1")
	Game.set_item_on("mist_reinforcements", false)
	check(ShopDefs.map_upgrade_level("mist_reinforcements") == 0 and Game.map_upgrades_on().is_empty(), "switched Off, you do not bring it")
	Game.set_item_on("mist_reinforcements", true)
	# In a match together: a level for each person (not a bot) who brings it, up to Level 4.
	var mr := ["mist_reinforcements"]
	check(ShopDefs.owners({1: {"maps": []}, 7: {"maps": mr}}, "mist_reinforcements") == 1, "in a match, one owner makes it Level 1")
	check(ShopDefs.owners({1: {"maps": mr}, 7: {"maps": mr}}, "mist_reinforcements") == 2, "two owners make it Level 2")
	check(ShopDefs.owners({1: {"maps": mr}, 7: {"maps": mr}, 8: {"maps": mr}, 9: {"maps": mr}, 10: {"maps": mr}}, "mist_reinforcements") == ShopDefs.MAP_LEVELS and ShopDefs.MAP_LEVELS == 4, "five make it no more than Level 4")
	check(ShopDefs.owners({1: {"maps": mr}, Net.BOT_BASE + 1: {"maps": mr}}, "mist_reinforcements") == 1, "a bot adds no level")
	check(not ShopDefs.anyone_has({1: {"maps": []}, 7: {}}, "mist_reinforcements"), "and with no owner it is off")
	var words_of := {2: "two", 3: "three"}
	check(str(d["desc"]).contains("%s Mist Rangers on each gate" % words_of[Garrison.GATE_ARCHERS]) and str(d["desc"]).contains("%s Mist Heavies" % words_of[Garrison.PORTAL_HEAVIES]) and (d["levels"] as Array).size() == ShopDefs.MAP_LEVELS, "its words count the Rangers and Heavies the game sends, level by level")
	# On Mist Bastion: a Mist Ranger on every gate, and every Mist Soldier 15% stronger.
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var was_fort_map := Game.fort_map
	var was_mode := Game.mode
	Game.mode = Game.Mode.FORT
	Game.fort_map = "bastion"
	var bw := World.new()
	space.add_child(bw)
	bw.setup(Game.Mode.FORT)
	bw.director.running = false
	check(bw.garrison != null and bw.garrison.reinforced and is_equal_approx(bw.garrison.power, Garrison.REINFORCED), "Mist Bastion knows it is reinforced (x%.2f)" % (bw.garrison.power if bw.garrison else 0.0))
	bw.garrison.tick(0.0)
	var perched := bw.allies.filter(func(a: Ally) -> bool: return a.perch != Vector3.INF and not a.dead)
	check(perched.size() == bw.fort.gates.size() and perched.all(func(a: Ally) -> bool: return a.kind == "mist_ranger"), "a Mist Ranger stands on each of the %d gates (%d)" % [bw.fort.gates.size(), perched.size()])
	var first: Ally = perched[0]
	check(first.global_position.y - bw.ground_at(first.global_position) > Fort.WALL_H - 1.5, "up on top of the gate (%.1f m)" % (first.global_position.y - bw.ground_at(first.global_position)))
	check(is_equal_approx(first.hp, float(Ally.HEALTH["mist_ranger"]) * Garrison.REINFORCED), "with 15% more health")
	first._physics_process(0.5)
	check(first.global_position.distance_to(first.perch) < 0.05, "and stays up there")
	# Its two bows: the Long Bow for what comes up the lane, the Crossbow for what is at the gate.
	var held := first._hand_mesh as WeaponVisual
	check(first.hand == "longbow" and held != null and held.weapon == "longbow" and is_equal_approx(held.body_size, WeaponDefs.held_size("longbow")), "it holds a Long Bow, at a player's size (%.2f)" % (held.body_size if held else 0.0))
	check(first.find_children("*", "MeshInstance3D", true, false).filter(func(mi: MeshInstance3D) -> bool: return mi.mesh == WeaponDefs.mesh("crossbow") or mi.mesh == WeaponDefs.mesh("bow")).is_empty(), "and nothing else: no second bow on it")
	var gate: Dictionary = bw.fort.gates[first.lane]
	var out: Vector3 = gate["dir"]
	for z: Zombie in bw.zombies.duplicate():
		z.release()
	var foot := (gate["at"] as Vector3) + out * 2.5
	check(bw.spawn_zombie("child_of_woods", Vector3(foot.x, 0, foot.z)), "a Child of the Woods comes to the gate")
	var breaker: Zombie = bw.zombies.back()
	breaker.set_physics_process(false)
	breaker.position = Vector3(foot.x, bw.ground_at(foot), foot.z)
	first._think = 0.0
	first._cooldown = 0.0
	var before := bw._projectiles.filter(func(pr: Projectile) -> bool: return pr.active and pr.garrison).size()
	first._tick_perch(0.016)
	var bolts := bw._projectiles.filter(func(pr: Projectile) -> bool: return pr.active and pr.garrison)
	check(first.hand == "crossbow" and held.weapon == "crossbow" and held.mesh == WeaponDefs.mesh("crossbow"), "what is at the foot of its gate gets the Crossbow, in place of the Long Bow (%s)" % first.hand)
	var crossbow_size := held.global_basis.get_scale().x
	check(absf(crossbow_size - WeaponDefs.held_size("crossbow")) < 0.05, "a Crossbow the size a player's is (%.2f, a player's %.2f)" % [crossbow_size, WeaponDefs.held_size("crossbow")])
	check(bolts.size() == before + 1 and is_equal_approx(first._cooldown, Ally.CROSSBOW_EVERY), "shot down at it, every %.2f s" % Ally.CROSSBOW_EVERY)
	var lean := first._lean_point()
	check(Vector2(lean.x - first.perch.x, lean.z - first.perch.z).dot(Vector2(out.x, out.z)) > 1.0, "leaning out over the parapet to do it")
	var outer := Vector2((gate["at"] as Vector3).x, (gate["at"] as Vector3).z).dot(Vector2(out.x, out.z)) + Fort.WALL_T * 0.5
	check(Vector2(lean.x, lean.z).dot(Vector2(out.x, out.z)) > outer and bw.has_line_of_sight(lean, breaker.centre()), "its bolts start past the wall's outer face, where no merlon is in the way")
	check(bw.fort.merlons.size() > 20 and bw.fort.merlons.all(func(m: Vector3) -> bool: return Vector2(m.x - first.perch.x, m.z - first.perch.z).length() > Fort.MERLON_W * 0.5 + 0.05 or absf(m.y - first.perch.y) > 1.5), "it stands in a gap between the merlons, not behind one")
	check(first._current == "CrossbowDown" and first._anim.has_animation("CrossbowDown"), "aiming down over the wall (%s)" % first._current)
	for i in 20:
		first._tick_perch(0.016)
	check(first._lean_to >= Ally.LEAN_MIN and first._lean_to <= Ally.LEAN_TILT and first._visual.rotation.x > 0.1, "bent out over the parapet as far as the shot needs (%.2f rad)" % first._visual.rotation.x)
	var hp0 := breaker.hp
	for i in 40:
		await frames(1)
	check(breaker.hp < hp0, "and the bolt strikes it (%.0f)" % (hp0 - breaker.hp))
	breaker.release()
	var lane_at := (gate["at"] as Vector3) + out * 28.0
	check(bw.spawn_zombie("child_of_woods", Vector3(lane_at.x, 0, lane_at.z)), "another comes up the lane")
	var walker_far: Zombie = bw.zombies.back()
	walker_far.set_physics_process(false)
	walker_far.position = Vector3(lane_at.x, bw.ground_at(lane_at), lane_at.z)
	first._think = 0.0
	first._cooldown = 0.0
	first._tick_perch(0.016)
	check(first._foe == walker_far and first.hand == "longbow" and is_equal_approx(first._cooldown, Ally.LONGBOW_EVERY), "what comes up the lane, %d m out, gets the Long Bow" % int(first.global_position.distance_to(walker_far.position)))
	for i in 30:
		first._tick_perch(0.016)
	check(is_zero_approx(first._visual.rotation.x) and is_zero_approx(first._visual.position.z), "standing up straight again to draw it")
	check(Ally.PERCH_REACH > Ally.GARRISON_SIGHT + 6.0, "which reaches further than its old bow (%d m)" % int(Ally.PERCH_REACH))
	walker_far.release()
	check(Ally.HANDS.size() <= 4 and Ally.KINDS.size() <= 32, "what it holds goes to the other phones with it")
	check(bw.garrison.on_lane(0) == 0, "the gate's Ranger is extra: the lane still musters its own guard")
	bw.garrison.tick(Garrison.FIRST)
	var walker: Ally = bw.allies.filter(func(a: Ally) -> bool: return a.perch == Vector3.INF and a.is_garrison()).back()
	check(is_equal_approx(walker.hp, float(Ally.HEALTH[walker.kind]) * Garrison.REINFORCED), "the Mist Soldiers that muster have 15% more health too")
	check(is_equal_approx(walker._garrison_power(), 1.15), "and deal 15% more")
	# Level by level, on fresh gates.
	var perched_at := func() -> Array:
		return bw.allies.filter(func(a: Ally) -> bool: return a.perch != Vector3.INF and not a.dead)
	var portal_guard := func() -> Array:
		return bw.allies.filter(func(a: Ally) -> bool: return a.kind == "mist_heavy" and a.lane < 0 and not a.dead)
	for level in [2, 3, 4]:
		for a: Ally in bw.allies.duplicate():
			if a.is_garrison():
				a.dead = true
		bw.garrison.set_level(level)
		bw.garrison._man_the_gates()
		var up: Array = perched_at.call()
		check(up.size() == bw.fort.gates.size() * Garrison.GATE_ARCHERS, "Level %d: two Mist Rangers on each gate (%d)" % [level, up.size()])
		var by_gate := {}
		for a: Ally in up:
			by_gate[a.lane] = by_gate.get(a.lane, []) + [a]
		var pair: Array = by_gate[0]
		check((pair[0] as Ally).perch.distance_to((pair[1] as Ally).perch) > 2.0 and absf((pair[0] as Ally).perch.y - (pair[1] as Ally).perch.y) < 0.01, "side by side along the wall (%.1f m apart)" % (pair[0] as Ally).perch.distance_to((pair[1] as Ally).perch))
		var kinds := up.map(func(a: Ally) -> String: return a.arrow_kind)
		if level >= 3:
			check(kinds.count("fire") == bw.fort.gates.size() and kinds.count("poison") == bw.fort.gates.size(), "Level %d: on each gate one shoots Fire Arrows, the other Poison Arrows" % level)
		else:
			check(kinds.all(func(k: String) -> bool: return k == ""), "Level 2: plain arrows")
		var guard: Array = portal_guard.call()
		if level >= 4:
			check(guard.size() == Garrison.PORTAL_HEAVIES and guard.all(func(a: Ally) -> bool: return a.fell_back and bw.fort.inside(a.global_position) and a.global_position.distance_to(bw.fort.heart_at) < Garrison.PORTAL_RING + 2.5), "Level 4: three Mist Heavies guard the Great Portal, in the courtyard")
		else:
			check(guard.is_empty(), "Level %d: no Mist Heavies at the portal yet" % level)
	# Level 3's arrows: one sets alight, the other poisons.
	bw.garrison_arrow(Vector3(0, 8, 0), Vector3(0, 8, 10), 10.0, "fire")
	bw.garrison_arrow(Vector3(0, 8, 0), Vector3(0, 8, 10), 10.0, "poison")
	var flying: Array = bw._projectiles.filter(func(pr: Projectile) -> bool: return pr.active and pr.garrison)
	check(flying.any(func(pr: Projectile) -> bool: return pr.fire) and flying.any(func(pr: Projectile) -> bool: return pr.poison == World.GARRISON_POISON), "a Fire Arrow burns and a Poison Arrow poisons")
	space.queue_free()
	Game.fort_map = was_fort_map
	Game.mode = was_mode
	Game.owned_items = saved_items
	await frames(2)
	# The Doubloon code: 2,000 every time, and the code itself is only a hash.
	check(Game.DOUBLOON_CODES.values() == [2000] and not Game.DOUBLOON_CODES.keys().any(func(k: String) -> bool: return k.length() != 64), "a code that pays 2,000 Doubloons, kept only as a hash")
	var key: String = Game.DOUBLOON_CODES.keys()[0]
	var purse := Game.doubloons
	check(Game.redeem_key(key)["result"] == "doubloons" and Game.doubloons == purse + 2000, "it pays 2,000")
	check(Game.redeem_key(key)["result"] == "doubloons" and Game.doubloons == purse + 4000, "and again, every time")
	Game.doubloons = purse
	# Weather: no rain or storm in The Mists; wind in the Valleys and on Mist Bastion, about one night in ten.
	var mists_wet := 0
	var village_windy := 0
	var valley_windy := 0
	for i in 2000:
		if Weather.roll("mists") in [Weather.Kind.RAIN, Weather.Kind.STORM]:
			mists_wet += 1
		if Weather.roll("village") == Weather.Kind.WINDY:
			village_windy += 1
		if Weather.roll("mesenlla") == Weather.Kind.WINDY:
			valley_windy += 1
	check(mists_wet == 0, "The Mists never have rain or storms")
	check(village_windy == 0, "the wind does not blow in The Village")
	check(valley_windy > 130 and valley_windy < 280, "and about one night in ten is windy in the Valleys (%d of 2000)" % valley_windy)
	check(Weather.allowed(Weather.Kind.STORM, "mists") == Weather.Kind.CLEAR and Weather.allowed(Weather.Kind.WINDY, "fort") == Weather.Kind.CLEAR and Weather.allowed(Weather.Kind.WINDY, "bastion") == Weather.Kind.WINDY, "a sent or forced weather a place cannot have is a clear night")
	var was_kind := w.weather.kind
	w.weather.set_kind(Weather.Kind.WINDY)
	check(not w.weather.is_wet() and w.weather._wind != null and w.weather._wind.visible and w.weather._wind.get_child_count() == 2, "a windy night has wind streaks and leaves, and is not wet")
	check(ResourceLoader.exists("res://assets/loops/wind_breeze.ogg") and Sfx._wind != null and Sfx._wind_target > -30.0, "and the breeze is heard")
	w.weather._process(0.016)
	var cam := w._player_camera_position()
	check(Vector2(w.weather._wind.global_position.x - cam.x, w.weather._wind.global_position.z - cam.z).length() < 0.1, "the wind blows wherever you are")
	w.weather.set_kind(was_kind)
	check(Sfx._wind_target < -50.0, "and it stops with the wind")
	# The Bandit: Dagger, Long Bow and 20 arrows.
	var cls := p.class_id
	var was_slots := p.slots.duplicate()
	var was_arrows := p.arrows
	p.setup_class("bandit")
	check(p.slots == ["dagger", "longbow"] and p.arrows == 20, "the Bandit starts with a Dagger, a Long Bow and 20 arrows")
	p.setup_class(cls)
	p.slots = was_slots
	p.arrows = was_arrows
	p._equip()
	# The Commander: Last Command every 35 s, a battle cry of voices alone, the Gunner's barrage on the spot.
	check(CommanderKit.LAST_CD == 35.0 and float(CommanderKit.LAST_ART["cd"]) == 35.0, "Last Command is ready every 35 s")
	check(Sfx.NAMES.has("command") and ResourceLoader.exists("res://assets/sounds/command.ogg"), "Command's cry is the new battle cry, voices without bells")
	check(ClassDefs.ALL["commander"]["hp"] == 110.0 and not (AbilityData.tree("commander")["specs"][0]["entry"]["add"] as Dictionary).has("max_hp"), "the Warlock no longer gives up health")
	check(float(WeaponDefs.ALL["war_staff"]["power"]) > 1.1, "and its War Staff hits harder")
	check(CommanderKit.STORM_DPS > 0.0 and CommanderKit.STORM_STRIKE_EVERY < 1.0, "its storm hurts everything inside all the while, and strikes more often")
	var m := Main.new()
	add_child(m)
	await frames(2)
	m.world = w
	m.hud = Hud.new()
	m.add_child(m.hud)
	m.show_command_map()
	await frames(2)
	var call := m.find_child("CallBarrage", true, false) as Button
	check(call != null and not call.disabled, "the Gunner can call the barrage at once, on the circle round itself")
	m.world = null
	m.queue_free()
	await frames(2)


## What every class, path, ability and Class Upgrade says, against what the game does (tests/text_audit.gd).
## Special attacks shown before they happen; damage over time and healing as numbers.
func _feedback_and_numbers() -> void:
	var cls := p.class_id
	var saved_items := Game.owned_items.duplicate()
	var saved_off := Game.switched_off.duplicate()
	var entry_of := func(key: String) -> Dictionary:
		for r: Dictionary in p.readiness():
			if r["key"] == key:
				return r
		return {}
	# The Great Keg: counted over the ability button, glowing when the keg is next, a keg in the air.
	p.setup_class("artificer")
	p.spec_id = "pyromaniac"
	Game.owned_items["great_keg"] = true
	Game.switched_off.erase("great_keg")
	p.bombs_thrown = 0
	var keg: Dictionary = entry_of.call("great_keg")
	check(not keg.is_empty() and keg["button"] == "art" and keg["need"] == PathUpgrades.GREAT_KEG_EVERY and keg["have"] == 0 and not keg["primed"], "the Great Keg counts its throws over the ability button")
	p.bombs_thrown = PathUpgrades.GREAT_KEG_EVERY - 1
	keg = entry_of.call("great_keg")
	check(keg["primed"] and keg["have"] == PathUpgrades.GREAT_KEG_EVERY - 1, "and is shown primed before the throw that is the keg")
	p.toast = ""
	p._throw_bombs()
	var kegs := w._projectiles.filter(func(q: Projectile) -> bool: return q.active and q.mesh == w._shot_mesh("keg"))
	check(kegs.size() == 1 and p.toast == "", "the keg flies as a keg, with no word after it (toast '%s')" % p.toast)
	check(not (entry_of.call("great_keg") as Dictionary)["primed"], "and the count starts again")
	# Breach Round: counted under the crosshair, and the musket glows while it is loaded.
	p.setup_class("commander")
	p.spec_id = "gunner"
	Game.owned_items["grapeshot"] = true
	Game.switched_off.erase("grapeshot")
	p.slots = ["musket", null]
	p.current = 0
	p._equip()
	p.musket_shots = PathUpgrades.BREACH_EVERY - 1
	p._primed_wait = 0.0
	p._tick_primed_glow(0.016)
	check((entry_of.call("grapeshot") as Dictionary).get("primed", false) and p.weapon_glows() and p._vm_mesh.material_overlay != null, "loaded Breach Round: its mark glows, and so does the musket")
	p.musket_shots = 0
	p._primed_wait = 0.0
	p._tick_primed_glow(0.016)
	check(not p.weapon_glows() and p._vm_mesh.material_overlay == null, "and the glow goes once it has gone off")
	# Killing Shot: armed, then resting.
	p.setup_class("ranger")
	p.slots = ["bow", null]
	p.current = 0
	p._equip()
	p.flags["killing_shot"] = true
	p._kill_shot_cd = 0.0
	check((entry_of.call("killing_shot") as Dictionary).get("primed", false), "Killing Shot shows armed before the shot")
	p._kill_shot_cd = 3.0
	check(not (entry_of.call("killing_shot") as Dictionary).get("primed", true), "and not while it rests")
	# A passive counted on hits (Cleaver): its own name and icon, from the skill tree.
	p.setup_class("infantry")
	p.slots = ["sword", null]
	p.current = 0
	p._equip()
	var cleaver := Player._find_ability(AbilityData.tree("infantry"), "cleaver")
	p._apply_ability(cleaver)
	var counted: Dictionary = entry_of.call("nth_cleaver")
	check(not counted.is_empty() and counted["name"] == cleaver["name"] and counted["icon"] == cleaver["icon"] and counted["need"] == 4, "Cleaver counts its hits under the crosshair: %s" % str(counted))
	for i in 3:
		p.fire("hit", {})
	check((entry_of.call("nth_cleaver") as Dictionary)["primed"], "and is primed for the fourth")
	for key: String in ["grapeshot", "great_keg", "killing_shot"]:
		var look: Dictionary = {"grapeshot": {"icon": ShopDefs.ITEMS["grapeshot"]["icon"]}, "great_keg": {"icon": ShopDefs.ITEMS["great_keg"]["icon"]}, "killing_shot": {"icon": "arrow+crown"}}[key]
		for glyph: String in str(look["icon"]).split("+"):
			check(Icons.exists(glyph), "%s's sign exists: %s" % [key, glyph])
	# Damage over time: numbers in its colour, for the one who put it on.
	w.spawn_zombie("normal", p.global_position + Vector3(0, 0, -4))
	var z: Zombie = w.zombies.back()
	z.set_physics_process(false)
	z.max_hp = 5000.0
	z.hp = 5000.0
	z.last_hitter = 0
	var numbers := w.damage_numbers
	var shown := func(color: Color) -> bool:
		return numbers._labels.any(func(l: Label3D) -> bool: return l.visible and l.modulate.is_equal_approx(color))
	z.add_dot(20.0, 2.0)
	for i in 30:
		z._tick_dot(0.016)
	check(shown.call(DamageNumbers.DOT_COLORS["poison"]), "poison ticks float up in green")
	z.add_dot(20.0, 2.0, true)
	z.poison_left = 0.0
	for i in 30:
		z._tick_dot(0.016)
	check(shown.call(DamageNumbers.DOT_COLORS["bleed"]), "bleeding in red")
	z.ignite(2.0)
	w.burn_tick(z)
	check(shown.call(DamageNumbers.DOT_COLORS["fire"]), "fire in orange")
	z.release()
	# Healing: green numbers over a summon you mend.
	p.setup_class("commander")
	w.spawn_ally("infantry", p.global_position + Vector3(2, 0, 0), 30.0)
	var friend: Ally = w.allies.back()
	friend.hp = 10.0
	HeavyArts.mend_summons(w, p.net_id(), friend.global_position, 3.0, 25.0)
	check(numbers._labels.any(func(l: Label3D) -> bool: return l.visible and l.text == "+25" and l.modulate.is_equal_approx(DamageNumbers.HEAL_COLOR)), "mending a summon shows +25 in green")
	# Mending from a friend's field is counted for that friend.
	p.hp = p.max_hp() - 30.0
	p.mended_by_friend(12.0, 77)
	check(is_equal_approx(float(p._mended_by.get(77, 0.0)), 12.0), "a friend's field's mending is told to that friend")
	p.mended_by_friend(50.0, 77)
	check(is_equal_approx(float(p._mended_by.get(77, 0.0)), 30.0), "only what it really healed")
	p._mended_by.clear()
	Game.owned_items = saved_items
	Game.switched_off = saved_off
	p.setup_class(cls)
	await frames(1)


## The Beastmaster's crow and pets, the Mesenlla beasts and bosses, the Wyverns, the Shapeshifter's
## forms and the Mesenlla familiar and items.
func _wilds_of_mesenlla() -> void:
	# Choosing a pet in the Armory changes it where it is: the page does not jump back to the top.
	var saved_items := Game.owned_items.duplicate()
	var saved_pet := Game.pet
	for pet: String in ShopDefs.PETS:
		Game.owned_items[pet] = true
	Game.choose_pet("wolf")
	var m := Main.new()
	add_child(m)
	await frames(2)
	m.show_armory("ranger")
	await frames(3)
	var choices := m.panel.find_children("Pet_raven", "Button", true, false)
	check(choices.size() == 1, "the Armory shows the Beastmaster's pets to choose from")
	var up: Node = choices[0]
	while up and not (up is ScrollContainer):
		up = up.get_parent()
	var scroll := up as ScrollContainer
	var content := scroll.get_child(0) as Control
	var stage: Node = m.panel.find_children("PetStage", "", true, false)[0]
	content.custom_minimum_size.y = scroll.size.y + 1200.0 # this square test window shows the whole page; a phone does not
	await frames(2)
	(scroll as DragScroll).scroll_to(240.0)
	await frames(1)
	var at := scroll.scroll_vertical
	(choices[0] as Button).pressed.emit()
	await frames(2)
	check(Game.pet == "raven", "pressing the Raven chooses it")
	check(is_instance_valid(stage) and is_instance_valid(content) and scroll.get_child(0) == content, "and the Armory is not built again")
	check(scroll.scroll_vertical == at and at > 0, "so it stays where it was scrolled to (%d, was %d)" % [scroll.scroll_vertical, at])
	check(stage.find_children("Raven", "Node3D", true, false).size() == 1, "and the stage shows the crow")
	m.queue_free()
	Game.owned_items = saved_items
	Game.choose_pet(saved_pet)
	await frames(2)
	# The crow moves: wings beat as it hovers, it flies in beats and glides, and it drops on what it strikes.
	var crow := BirdRig.new("crow")
	add_child(crow)
	crow.set_process(false)
	var lifts: Array[float] = []
	var folds: Array[float] = []
	for i in 60:
		crow.advance(1.0 / 60.0)
		lifts.append(crow.shoulders[0].rotation.z)
		folds.append(crow.elbows[0].rotation.y)
	check(lifts.max() - lifts.min() > 1.0, "hovering, its wings beat (%.2f rad)" % (lifts.max() - lifts.min()))
	check(folds.max() > 0.5, "and fold at the elbow on the way up")
	check(is_equal_approx(crow.shoulders[1].rotation.z, -crow.shoulders[0].rotation.z), "both wings together")
	check(crow.body.rotation.x < -0.2 and crow.feet.rotation.x < 0.6, "it hangs upright with its feet down")
	crow.moving = true
	for i in 120: crow.advance(1.0 / 60.0)
	check(crow.body.rotation.x > 0.0 and crow.feet.rotation.x > 1.2, "flying, it leans forward and tucks its feet")
	var still := 0
	var beat := 0
	for i in 150:
		crow.advance(1.0 / 60.0)
		if absf(crow.shoulders[0].rotation.z - 0.14) < 0.05: still += 1
		else: beat += 1
	check(still > 15 and beat > 40, "it beats its wings and glides between beats (%d glide frames, %d beating)" % [still, beat])
	crow.moving = false
	crow.strike()
	var lowest := 0.0
	var talons := 9.0
	var peck := 0.0
	for i in int(BirdRig.STRIKE_TIME * 60.0) + 30:
		crow.advance(1.0 / 60.0)
		lowest = minf(lowest, crow.body.position.y)
		talons = minf(talons, crow.feet.rotation.x)
		peck = maxf(peck, crow.head.rotation.x)
	check(lowest < -crow.dive * 0.9, "striking, it drops on its prey (%.2f m)" % lowest)
	check(talons < -0.8 and peck > 0.6, "throws its talons forward and pecks")
	check(not crow.striking() and crow.body.position.y > -0.2, "and climbs back to where it was")
	crow.queue_free()
	# Every bird is of the same rig: the Carrion Crow, the Eagle and the Mist Eagle, and the Raven familiar.
	for kind: String in ["carrion", "eagle", "mist_eagle"]:
		var made: Node3D = EnemyModels.build("crow") if kind == "carrion" else MesenllaModels.build(kind)
		var bird := made.get_meta("bird") as BirdRig
		check(bird != null and bird.kind == kind and made.get_meta("wing_l") == bird.shoulders[1], "the %s is a posed bird" % kind)
		made.free()
	var eagle := BirdRig.new("eagle")
	add_child(eagle)
	eagle.set_process(false)
	check(eagle.scale.x > 1.4 and BirdRig.KINDS["eagle"]["flight"] < BirdRig.KINDS["crow"]["flight"], "an eagle is bigger, with slower beats than a crow's")
	eagle.moving = true
	var soared := 0
	for i in 240:
		eagle.advance(1.0 / 60.0)
		if absf(eagle.shoulders[0].rotation.z - 0.14) < 0.05: soared += 1
	check(soared > 60, "and soars longer between them (%d of 240 frames)" % soared)
	# A dive: swept back and folded, then near the ground the talons forward, and a rake as it pulls up.
	eagle.stoop(true)
	eagle.steep = 1.0
	eagle.low = 12.0
	for i in 30: eagle.advance(1.0 / 60.0)
	check(eagle.shoulders[0].rotation.y > 0.8 and eagle.elbows[0].rotation.y > 1.0 and eagle.body.rotation.x > 0.7, "diving, it sweeps its wings back and folds them, head down the line of its fall")
	eagle.low = 0.8
	for i in 20: eagle.advance(1.0 / 60.0)
	check(eagle.feet.rotation.x < -0.5, "near the ground its talons come forward")
	eagle.stoop(false)
	eagle.advance(1.0 / 60.0)
	check(eagle._flare > 0.0 and eagle.feet.rotation.x < 0.0, "and it rakes as it pulls up")
	eagle.restart()
	eagle.screeching = true
	for i in 30: eagle.advance(1.0 / 60.0)
	check(eagle.jaw.rotation.x > 0.3 and eagle.head.rotation.x > 0.5, "before a dive it hangs screeching, head out at its prey")
	eagle.queue_free()
	p.activate_power("raven")
	var familiar := p._familiars["raven"] as Node3D
	var mini: BirdRig = familiar.get_child(0) as BirdRig
	check(mini != null and mini.find_children("*", "MeshInstance3D", true, false).all(func(mi: MeshInstance3D) -> bool: return mi.layers == 2), "the Raven familiar is a little bird in view of your hands")
	var span := AABB()
	var first_part := true
	for mi: MeshInstance3D in mini.find_children("*", "MeshInstance3D", true, false):
		var part := familiar.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		span = part if first_part else span.merge(part)
		first_part = false
	var daemon_width := PowerDefs.mesh("daemon").get_aabb().size.x * 0.22
	check(span.size.x < daemon_width * 1.4 and span.size.x > daemon_width * 0.6, "no bigger than the other familiars beside it (%.2f m across, the Daemon %.2f m)" % [span.size.x, daemon_width])
	var flap := mini.shoulders[0].rotation.z
	await frames(10)
	check(not is_equal_approx(flap, mini.shoulders[0].rotation.z), "beating its wings")
	p.powers["raven"] = 0.0
	p._tick_powers(0.016)
	# In the game: the Beastmaster's raven strikes when it bites.
	w.spawn_ally("raven", p.global_position + Vector3(3, 0, 0), 20.0)
	var raven: Ally = w.allies.back()
	check(raven._raven != null and raven._raven.is_inside_tree(), "the Beastmaster's raven is the crow")
	raven._attack_left = 0.25
	raven._move_wolf(0.016, false)
	check(raven._raven.striking(), "and it dives on what it bites")
	w.remove_ally(raven)
	await _mesenlla_finds()
	await _changelog_and_atlas()


## The Changelog in cards by kind, and where the places beyond the Mists sit on the map.
func _changelog_and_atlas() -> void:
	var vs := ChangelogPanel.versions(ChangelogPanel.notes())
	var current := str(ProjectSettings.get_setting("application/config/version")).get_slice("-dev.", 0)
	check(vs.size() > 10 and (str(vs[0]["number"]).begins_with("Development") or str(vs[0]["number"]) == current) and ChangelogPanel.count(vs[0]) > 0, "the Changelog reads every version, newest first")
	var released: Dictionary = vs.filter(func(v: Dictionary) -> bool: return str(v["number"]) == "0.21.4")[0]
	check(released["name"] == "A Portal Worth Defending" and released["date"] == "11 November 2026", "with each version's name and date")
	check(ChangelogPanel.category("Fixes")[1] == "Fixes" and ChangelogPanel.category("The wilds of Mesenlla")[1] == "Enemies" and ChangelogPanel.category("Spectator Mode")[1] == "Playing together", "each part is marked by what it is about")
	for c: Array in ChangelogPanel.CATEGORIES + [ChangelogPanel.OTHER]:
		check(Icons.exists(c[2]), "%s has its icon" % c[1])
	var long := "**Lead words.** " + "A first sentence that runs on for a while. ".repeat(6)
	check(ChangelogPanel.brief(long).length() < long.length() and ChangelogPanel.brief(long).begins_with("**Lead words.**"), "a long change shows its gist first")
	check(ChangelogPanel.bbcode("**Bold** and [square]") == "[b][color=#ffffff]Bold[/color][/b] and [lb]square]", "bold stands out; brackets stay as written")
	check(ChangelogPanel.bbcode("*Once upon a time.* **Then** this") == "[i]Once upon a time.[/i] [b][color=#ffffff]Then[/color][/b] this", "italics too")
	var told := ChangelogPanel.versions(ChangelogPanel.parse("## 1.0.0 — Told (1 January 2027)\n\n*A story.* What came.\n\n### Fixes\n- One.\n"))
	check((told[0]["intro"] as Array) == ["*A story.* What came."] and (told[0]["parts"] as Array).size() == 1 and told[0]["parts"][0]["title"] == "Fixes", "words before a version's first part are its intro, not a card of their own")
	var m := Main.new()
	add_child(m)
	await frames(2)
	# The title screen fits, down to its foot; what to do at each place is said in a line or two.
	var tall := get_viewport().get_visible_rect().size
	m.show_menu()
	await frames(3)
	var foot := m.panel.find_child("Foot", true, false) as Control
	check(foot != null and foot.get_child_count() >= 7 and foot.get_global_rect().end.y <= tall.y and foot.get_global_rect().end.x <= tall.x + 1.0 and foot.get_children().all(func(c: Control) -> bool: return c.get_global_rect().end.y <= tall.y),
		"every button of the title screen is on the screen (%s in %s)" % [foot.get_global_rect() if foot else Rect2(), tall])
	check(Places.ALL.values().all(func(p: Dictionary) -> bool: return str(p.get("goal", "")).length() in range(30, 111) and (p["tips"] as Array).all(func(t: String) -> bool: return t.length() <= 90)),
		"each place says what to do there in at most 110 characters, and its hints in 90")
	m.show_conquest_picker()
	await frames(3)
	var sky := m.panel.find_child("WorldAtlas", true, false) as WorldAtlas
	var titles := m.panel.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(sky.view == WorldAtlas.CONQUESTS and titles.has(Main.CONQUESTS) and titles.has(Places.ALL["astravale"]["goal"]) and not (m.panel.find_child("View_" + WorldAtlas.WORLD, true, false) as Control).is_visible_in_tree(), "Conquest has a chart of its own, under the Navy's name")
	Game.conquest = false
	m.show_changelog()
	await frames(3)
	var page := m.panel as ChangelogPanel
	var cards := func() -> int: return page._body.get_children().filter(func(n: Node) -> bool: return n.has_meta("list")).size()
	check(page._rail.get_child_count() == vs.size() and cards.call() == (vs[0]["parts"] as Array).size(), "the screen lists the versions and shows the newest in cards (%d)" % cards.call())
	var intros := page._body.find_children("Intro", "RichTextLabel", true, false)
	check(intros.size() == (vs[0]["intro"] as Array).size() and (intros.is_empty() or (intros[0] as RichTextLabel).get_parsed_text().length() > 40), "with its intro over its cards")
	page.show_version(1)
	await frames(2)
	check(cards.call() == (vs[1]["parts"] as Array).size(), "and another version when it is chosen (%d)" % cards.call())
	m.queue_free()
	await frames(1)
	var bastion: Vector2 = WorldAtlas.SPOTS["bastion"]
	var valleys: Vector2 = WorldAtlas.SPOTS["mesenlla"]
	check(bastion.x >= 0.79 and bastion.y >= 0.34, "Mist Bastion sits down among the peaks, not on top of them")
	check(valleys.y >= 0.75 and valleys.y - bastion.y > 0.35, "and the Valleys of Mesenlla further down the map")


## The Stone Sprite, the Mistberry Draught and the Antler Charm: found only beyond the Mists.
func _mesenlla_finds() -> void:
	for id: String in ["stone_sprite", "mistberry_draught", "antler_charm"]:
		var d: Dictionary = PowerDefs.ALL[id]
		check(d["maps"] == SpawnRules.MESENLLA and is_equal_approx(float(d["time"]), 20.0), "%s is found only in Mesenlla, for 20 seconds" % id)
		var badge := ClassPresentation.map_tag(d)
		check((badge.get_child(0) as Label).text == "Map Exclusive · Mesenlla", "%s is tagged Map Exclusive · Mesenlla" % id)
		badge.free()
		for glyph: String in Icons.power(id).split("+"):
			check(Icons.exists(glyph), "%s's sign exists: %s" % [id, glyph])
	check(PowerDefs.title("mistberry_draught") == "Mistberry Draught" and PowerDefs.title("speed") == "Speed Potion", "the Draught and the Charm keep their own names")
	var village := {}
	var valleys := {}
	for i in 400:
		village[PowerDefs.pick_potion("village")] = true
		valleys[PowerDefs.pick_potion("mesenlla")] = true
		village[PowerDefs.pick_familiar("village")] = true
		valleys[PowerDefs.pick_familiar("bastion")] = true
	check(not village.has("stone_sprite") and not village.has("mistberry_draught") and not village.has("antler_charm"), "none of them turns up in the Village")
	check(valleys.has("stone_sprite") and valleys.has("mistberry_draught") and valleys.has("antler_charm"), "all of them turn up beyond the Mists")
	check(str(PowerDefs.ALL["stone_sprite"]["desc"]).contains("recharges in %s s" % PowerDefs.STONE_INTERVAL), "the Stone Sprite says how often its ward rises")
	check(str(PowerDefs.ALL["mistberry_draught"]["desc"]).contains("%s health per second" % PowerDefs.MISTBERRY_HEAL), "the Draught says how fast it mends")
	check(str(PowerDefs.ALL["antler_charm"]["desc"]).contains("for %s s" % PowerDefs.ANTLER_ROOT) and str(PowerDefs.ALL["antler_charm"]["desc"]).contains("every %s s" % PowerDefs.ANTLER_AGAIN), "the Charm says how long the vines hold")
	# The Stone Sprite: its ward takes the next blow and throws back whoever struck.
	p.setup_class("heavy")
	p.hp = p.max_hp()
	p.guard_left = 0.0
	p.activate_power("stone_sprite")
	check(p.stone_ward and p._ward_stones.visible, "the Stone Sprite raises a ward of stones about you")
	w.spawn_zombie("normal", p.global_position + Vector3(0, 0, -1.5))
	var z: Zombie = w.zombies.back()
	z.set_physics_process(false)
	var hp0 := p.hp
	p.hurt(30.0, z.position, z)
	check(p.hp == hp0 and not p.stone_ward, "it takes the blow")
	check(z._stun > 0.0 and z._knock.length() > 1.0, "and throws back whoever struck")
	p.hurt(10.0, z.position, z)
	check(p.hp < hp0, "the next blow lands")
	p._tick_powers(PowerDefs.STONE_INTERVAL + 0.1)
	check(p.stone_ward, "until the ward rises again, %d seconds later" % int(PowerDefs.STONE_INTERVAL))
	check(p.readiness().any(func(r: Dictionary) -> bool: return r["key"] == "stone_ward" and r["primed"]), "and you can see that it is up")
	p.powers["stone_sprite"] = 0.0
	p._tick_powers(0.016)
	# The Mistberry Draught: mist where you walk; in it you are hidden and you mend.
	p.hp = p.max_hp() - 40.0
	p.activate_power("mistberry_draught")
	p._tick_powers(0.016)
	check(p.in_mist and p.is_unseen(), "the Draught leaves mist where you stand, and hides you in it")
	var mending := p.hp
	for i in 30:
		p._tick_powers(1.0 / 30.0)
	check(p.hp > mending + PowerDefs.MISTBERRY_HEAL * 0.8, "and mends you (%.1f a second)" % (p.hp - mending))
	check(w._mist_patches.any(func(m: CPUParticles3D) -> bool: return m.emitting), "the mist can be seen")
	var away := p.global_position
	p.powers.erase("mistberry_draught")
	p.global_position = away + Vector3(20, 0, 0)
	p._tick_powers(0.016)
	check(not p.in_mist and not p.is_unseen(), "out of it, you are seen again")
	p.global_position = away
	p._mistberry.clear()
	p._tick_powers(0.016)
	# The Antler Charm: your blows root what they hit.
	z.root_left = 0.0
	z._stun = 0.0
	z._root_again = -100.0
	p.activate_power("antler_charm")
	p.on_melee_connect(z, WeaponDefs.ALL["sword"])
	check(z.root_left > 0.0 and z._vines and z._vines.visible, "the Antler Charm's vines hold what you hit")
	z.state = Zombie.State.CHASE
	check(z._desired_speed() == 0.0, "it cannot move")
	z.root_left = 0.0
	p.on_melee_connect(z, WeaponDefs.ALL["sword"])
	check(z.root_left == 0.0, "nor be caught again straight away")
	z._root_again = w.now - 0.1
	p.on_shot_connect(z)
	check(z.root_left > 0.0, "arrows catch it too, once its %d seconds are up" % int(PowerDefs.ANTLER_AGAIN))
	p.powers.erase("antler_charm")
	z.release()
	p.setup_class("heavy")


func _text_audit() -> void:
	var problems: Array[String] = (load("res://tests/text_audit.gd").new() as RefCounted).run()
	for problem in problems:
		check(false, problem)
	check(problems.is_empty(), "every number on a class, path, ability and Class Upgrade is the game's own (%d wrong)" % problems.size())



## Mario's list of 16 November: the Armory's locked classes, keeping places in Settings, the Codex and
## the Sandbox, icons, the Raven familiar's size, freezing, the Woodland Cavalry, Mist Bastion's
## soldiers, archers, battlements and hollows, and what Children of the Woods carry.
func _requests_1116() -> void:
	var m: Main = Main.new()
	add_child(m)
	await frames(2)
	# Settings: a new difficulty, or a new graphics level, leaves the page where it was.
	var saved_difficulty := Game.difficulty
	var saved_quality := Game.quality
	var saved_auto := Game.quality_auto
	m.show_menu()
	await frames(2)
	# A window short enough for the Settings page to scroll.
	var window_was := get_window().size
	get_window().size = Vector2i(1152, 380)
	m.show_settings()
	await frames(3)
	var settings := m.ui_layer.find_children("SettingsScroll", "DragScroll", true, false).back() as DragScroll
	settings.scroll_to(160.0)
	await frames(1)
	var settings_at := float(settings.scroll_vertical)
	check(settings_at > 40.0, "Settings scrolls (%.0f)" % settings_at)
	var pressed := func(text: String) -> void:
		for b: Button in m.ui_layer.find_children("*", "Button", true, false):
			if b.text == text and b.is_visible_in_tree() and not b.is_queued_for_deletion():
				b.pressed.emit()
				return
	var again := m.ui_layer.find_children("SettingsScroll", "DragScroll", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(m.ui_layer.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text != "Hard"), "how hard a match is is not a setting")
	var world_before := m.world
	pressed.call("Low" if Game.quality != 0 or Game.quality_auto else "Medium")
	await frames(4)
	again = m.ui_layer.find_children("SettingsScroll", "DragScroll", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(again.size() == 1 and absf(float((again[0] as DragScroll).scroll_vertical) - settings_at) < 2.0, "a new graphics level keeps you in Settings, where you were, not back at the main menu")
	check(m.world != world_before and m.world.mode == Game.Mode.MENU, "with the scene behind it built again at that level")
	get_window().size = window_was
	m.show_map_picker()
	await frames(3)
	pressed.call("Hard" if Game.difficulty != 2 else "Easy")
	await frames(3)
	check(Game.difficulty == (2 if saved_difficulty != 2 else 0) and m.panel.find_child("PlayHere", true, false) != null, "it is chosen with the place, on the map")
	m.show_menu()
	await frames(2)
	Game.difficulty = saved_difficulty
	Game.quality = saved_quality
	Game.quality_auto = saved_auto
	Game.apply_quality()
	# The Codex and the Sandbox: no War Wyvern Rider of its own; the Fallen Revenant with the Fallen
	# heroes; an enemy's description hidden until you have killed one.
	check(CodexPanel.enemy_group("fallen_revenant") == CodexPanel.enemy_group("hero_infantry"), "the Fallen Revenant is one of the Fallen heroes")
	var saved_kills := Game.killed_kinds.duplicate()
	Game.killed_kinds = {"bear": true}
	var codex := CodexPanel.new()
	add_child(codex)
	codex._list = VBoxContainer.new()
	codex.add_child(codex._list)
	codex._enemies()
	var codex_texts := codex._list.find_children("*", "RichTextLabel", true, false).map(func(l: RichTextLabel) -> String: return l.get_parsed_text())
	var enemy_names := codex._list.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(not enemy_names.has(ZombieDefs.ALL["wyvern_rider"]["name"]), "the Codex has no War Wyvern Rider of its own")
	check(codex_texts.has(ZombieDefs.ALL["bear"]["desc"]) and not codex_texts.has(ZombieDefs.ALL["mist_bear"]["desc"]) and codex_texts.has(CodexPanel.HIDDEN_ENEMY), "it tells you about the enemies you have killed, and not yet the others")
	codex.queue_free()
	var saved_mode := Game.mode
	Game.mode = Game.Mode.SANDBOX
	Game.note_killed("mist_bear")
	check(not Game.has_killed("mist_bear"), "a kill in the Sandbox doesn't count")
	Game.mode = Game.Mode.NIGHT
	Game.note_killed("mist_bear")
	check(Game.has_killed("mist_bear"), "a kill in a match does")
	Game.mode = saved_mode
	Game.killed_kinds = saved_kills
	# Icons: the new ones exist and differ from what they replaced.
	for pair: Array in [["mist_bear", "mist_bear"], ["mist_eagle", "mist_eagle"], ["mist_elemental", "mist_elemental"], ["storm_elemental", "storm_elemental"], ["woodland_cavalry", "woodland_cavalry"]]:
		check(ZombieDefs.ALL[pair[0]]["icon"] == pair[1] and Icons.glyph(pair[1]) != null, "%s has its own icon" % pair[0])
	check(str(ZombieDefs.ALL["veil_regent"]["icon"]).ends_with("+crown") and ["great_revenant_elemental", "war_wyvern"].all(func(b: String) -> bool: return str(ZombieDefs.ALL[b]["icon"]).ends_with("+crown")), "the Veil Regent wears a crown like the other bosses")
	check(Icons.power("daemon") == "daemon" and Icons.power("daemon") != ZombieDefs.ALL["mimic"]["icon"], "the Daemon has an icon of its own")
	var invisible_icon := ""
	for entry: Dictionary in StatusCatalog.TIMED:
		if entry["field"] == "invis_left":
			invisible_icon = entry["icon"]
	check(invisible_icon == "invisible" and BanditKit.ARTS[""]["icon"] == "invisible", "Invisible has its own icon, apart from Unseen's closed eye")
	# Children of the Woods: mostly blades and flails; spears, bows and crossbows now and then.
	var def: Dictionary = ZombieDefs.ALL["child_of_woods"]
	var far := 0
	for i in 4000:
		var picked: String = def["weapons"][Zombie.pick_weighted(def["weapon_odds"])]
		if WeaponDefs.is_ranged(picked) or picked == "spear":
			far += 1
	check(absf(far / 4000.0 - 3.0 / 11.0) < 0.03, "about 27%% of them carry a spear or something to shoot (%.1f%%)" % (far / 40.0))
	# Mist Bastion: soldiers fall back through a broken gate from anywhere before it; battlements are
	# walls to auto-jump; the dry hollows have no unseen walls.
	var saved_map := Game.fort_map
	Game.fort_map = "bastion"
	Game.mode = Game.Mode.FORT
	# A world of its own, so nothing of the title screen's map behind it gets in the way.
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var bw := World.new()
	space.add_child(bw)
	bw.setup(Game.Mode.FORT)
	bw.director.running = false
	for z: Zombie in bw.zombies.duplicate(): z.release()
	var east: Dictionary = bw.fort.gates[2]
	var out: Vector3 = east["dir"]
	var heavy := bw.spawn_garrison("mist_heavy", 2, bw.garrison.mark(2, "post"), bw.garrison.mark(2, "post"))
	bw.fort.hit_gate(east, 99999.0, east["at"])
	# Where one stood still for good: 1.5 m from the gate's mouth, a metre off its middle.
	heavy.global_position = (east["at"] as Vector3) + out * 5.1 + out.cross(Vector3.UP) * 1.05
	heavy.global_position.y = bw.ground_at(heavy.global_position)
	await frames(240)
	check(bw.fort.inside(heavy.global_position) and heavy.fell_back, "a Mist Soldier before a fallen gate goes in to the portal, from anywhere (%s)" % heavy.global_position)
	var merlon: Vector3 = bw.fort.merlons[bw.fort.merlons.size() / 2]
	# Stand on the wall walk just inside a merlon, facing it.
	var pl := bw.player
	pl.set_physics_process(false)
	var walk_out := Vector3.ZERO
	for g: Dictionary in bw.fort.gates:
		var d: Vector3 = g["dir"]
		var rel := merlon - (g["at"] as Vector3)
		if absf(rel.dot(d)) < Fort.WALL_T:
			walk_out = d
	if walk_out == Vector3.ZERO:
		walk_out = (Vector3(merlon.x, 0, merlon.z) - Vector3(bw.fort.heart_at.x, 0, bw.fort.heart_at.z)).normalized()
	pl.global_position = merlon - walk_out * 0.9 + Vector3.UP * 0.05
	await frames(2)
	check(not pl._should_auto_jump(walk_out), "walking up to a battlement, auto-jump leaves it alone")
	for spot: Vector2 in [Vector2(-28.4, 57.9), Vector2(-59.6, 92.3)]:
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 4.0
		q.shape = ball
		q.collision_mask = Terrain.BARRIER
		q.transform = Transform3D(Basis(), Vector3(spot.x, bw.ground_at(Vector3(spot.x, 0, spot.y)) + 1.0, spot.y))
		check(bw.get_world_3d().direct_space_state.intersect_shape(q, 4).is_empty() and bw.terrain.is_walkable(spot.x, spot.y), "no unseen wall in the dry hollow at %s" % spot)
	# Both flyers leave their spawn when there is no player in their sight.
	for kind: String in ["eagle", "mist_eagle"]:
		var launch := bw.fort.heart_at + Vector3(0, 8, -55)
		if not bw.spawn_zombie(kind, launch):
			check(false, "%s spawns outside Mist Bastion" % kind)
			continue
		var bird: Zombie = bw.zombies.back()
		bird._sees = false
		bird._clear = false
		var before := Vector2(bird.position.x - bw.fort.heart_at.x, bird.position.z - bw.fort.heart_at.z).length()
		for i in 120:
			bird._fly(pl, Vector3.ZERO, before, 1.0 / 60.0)
		var after := Vector2(bird.position.x - bw.fort.heart_at.x, bird.position.z - bw.fort.heart_at.z).length()
		check(before - after > 8.0, "%s approaches Mist Bastion while it has no target in sight" % kind)
		bird.release()
	# Freezing a Child of the Woods turns all of it to ice, its leaves and bark too; thawed, all comes back.
	var at := bw.fort.heart_at + Vector3(0, 0, 8)
	bw.spawn_zombie("child_of_woods", at)
	var child := _nearest_zombie(at, bw)
	check(child != null and child.type_id == "child_of_woods", "a Child of the Woods to freeze")
	if child:
		var worn := child._parts.filter(func(mi: MeshInstance3D) -> bool: return mi.has_meta("own_material"))
		check(worn.size() >= 2, "its leaves, bark and eyes are of its body (%d parts)" % worn.size())
		child.freeze(1.0)
		check(child._parts.all(func(mi: MeshInstance3D) -> bool: return mi.material_override == Zombie.ice_material()), "frozen, every part of it is ice")
		child._show_frozen(0.0)
		check(worn.all(func(mi: MeshInstance3D) -> bool: return mi.material_override == mi.get_meta("own_material")), "and thawed, its own look comes back")
		child.release()
	# The Woodland Cavalry: a jointed bear in harness under a rider who sits in its saddle.
	bw.spawn_zombie("woodland_cavalry", at)
	var cav := _nearest_zombie(at, bw)
	check(cav != null and cav.type_id == "woodland_cavalry" and cav._mounted, "a Woodland Cavalry rides out")
	if cav:
		cav.set_physics_process(false)
		var bear := cav._horse_node
		check(bear != null and not (bear is MeshInstance3D) and bear.get_node_or_null("Rig/Hind/Torso/Saddle") != null and bear.get_node_or_null("Rig/Hind/Torso/Head/Jaw") != null, "on a bear of jointed legs, head and jaw, with a saddle")
		check(["Ride", "RideCharge", "RideThrust", "RideBrandish"].all(func(n: String) -> bool: return Net.ANIMS.has(n) and cav._anim.has_animation(n)), "the rider's riding moves, on every phone")
		var leg := bear.get_node("Rig/Hind/Torso/LegFL") as Node3D
		cav._current_anim = ""
		cav._play("RideCharge", 1.0, 0.0)
		var swings: Array[float] = []
		for i in 30:
			cav._tick_mount(1.0 / 30.0, 7.0)
			swings.append(leg.rotation.x)
		check(swings.max() - swings.min() > 0.4, "the spear couched, the bear gallops (%.2f rad of stride)" % (swings.max() - swings.min()))
		var seat := (bear.get_node("Rig/Hind/Torso/Saddle") as Node3D).global_position
		var hips := cav._visual.global_position + cav._visual.global_basis.y.normalized() * cav._rider_hip() * cav._visual.scale.y
		check(hips.distance_to(seat) < 0.1, "with the rider in the saddle (%.2f m off)" % hips.distance_to(seat))
		cav._current_anim = ""
		cav._play("RideBrandish", 1.0, 0.0)
		for i in 30:
			cav._tick_mount(1.0 / 30.0, 2.0)
		var hind := bear.get_node("Rig/Hind") as Node3D
		check(hind.rotation.x < -0.25 and hind.rotation.x > -0.7, "wheeling round, the spear brandished, the bear half rears (%.2f rad)" % hind.rotation.x)
		check(cav._visual.global_position.y > seat.y - 0.3, "and its rider goes up with it")
		cav._current_anim = ""
		cav._play("RideThrust", 1.0, 0.0)
		cav._tick_mount(1.0 / 30.0, 7.0)
		check(str(bear.get_meta("act_state", "")) == "m_swipe", "the spear driven home, the bear rakes with a paw")
		cav.freeze(1.0)
		check(bear.find_children("*", "MeshInstance3D", true, false).all(func(mi: MeshInstance3D) -> bool: return mi.material_override == Zombie.ice_material()), "frozen, the bear is ice too")
		cav._show_frozen(0.0)
		cav.hp = cav.max_hp * 0.3
		cav._check_dismount()
		check(not cav._mounted and bear.visible and bear.top_level and cav._mount_fall > 0.0, "brought down, the bear falls where it is and its rider fights on foot")
		for i in 70:
			cav._tick_mount_fall(1.0 / 30.0)
		check(not bear.visible and not bear.top_level, "then it is gone")
		cav.release()
	space.queue_free()
	Game.fort_map = saved_map
	Game.mode = Game.Mode.NIGHT
	m.queue_free()


func _nearest_zombie(at: Vector3, in_world: World) -> Zombie:
	var best: Zombie = null
	for z: Zombie in in_world.zombies:
		if z.active and (best == null or z.position.distance_to(at) < best.position.distance_to(at)):
			best = z
	return best



## The Sunken Crown: the six weapons of the coast of Vael.
## The Sunken Crown, stage 2: Port Vael, its Mist Tide, its salvage and its creatures.
## Fontanova, the first island of the Archipelagos of the Forgotten Gods: listed everywhere a place is,
## an island ringed by sea that drowns you out of your depth, its rope bridges and its grotto, its
## flora moving in the wind, and the title screen it now is.
func _fontanova() -> void:
	check(Game.MAPS.has("fontanova") and "fontanova" in Game.VERSUS_MAPS and "fontanova" in Board.MAPS and "fontanova" in Game.ARCHIPELAGO_MAPS, "Fontanova can be chosen for the night and for versus, and has its boards")
	check(Places.ORDER.has("fontanova") and Places.ALL["fontanova"]["tips"].size() == 3 and str(Places.ALL["fontanova"]["lore"]).length() > 80, "it has its page, its lore and its tips")
	check(WorldAtlas.SEA_SPOTS.has("fontanova") and not WorldAtlas.SPOTS.has("fontanova") and WorldAtlas.view_of("fontanova") == WorldAtlas.ARCHIPELAGO and WorldAtlas.LINKS.has(["vael", "fontanova", false]), "on the Archipelago's chart, the crossing from Port Vael leads to it")
	check(PlacePicture.of("fontanova") != null and Icons.exists("map_fontanova"), "its loading view and its icon")
	check(Sfx.MUSIC_SETS.has("fontanova") and (Sfx.MUSIC_SETS["fontanova"] as Array).all(func(n: String) -> bool: return ResourceLoader.exists("res://assets/music/%s.ogg" % n)), "its own music, night, hunted and dawn")
	check(Director.DAWN_SOUNDS.get("fontanova", "") == "dawn_fontanova" and Sfx.NAMES.has("dawn_fontanova") and Net.SOUNDS.has("dawn_fontanova"), "and its own sound at dawn")
	check(Sfx.MUSIC_SETS["menu"][0] == "conquest_title" and ResourceLoader.exists("res://assets/music/conquest_title.ogg"), "the main menu has Times of Conquest's own theme")
	var apart := true
	for t in [0.0, 40.0, 300.0]: # (the title's ships keep clear of each other for ever)
		for a in TitleFleet.SHIPS.size():
			for b in a:
				apart = apart and TitleFleet.keeps(t, TitleFleet.SHIPS[a][2], a).origin.distance_to(TitleFleet.keeps(t, TitleFleet.SHIPS[b][2], b).origin) > 24.0
	check(apart and TitleFleet._curve(0, 0.0, 0) == TitleFleet.SHOTS[0][0] and TitleFleet._curve(TitleFleet.SHOTS.size() - 1, 1.0, 0).is_equal_approx(TitleFleet.SHOTS[0][0]), "the title's fleet keeps its places, and the camera comes round without a cut")
	check(World.MENU_TOUR_FONTANOVA.size() >= 6 and World.MENU_TOUR_FONTANOVA.all(func(p: Array) -> bool: return absf(p[0].x) < 166.0 and absf(p[0].z) < 166.0), "Fontanova's tour is kept")
	check("fontanova" in Weather.WINDY_MAPS, "the wind blows there some nights")
	var was_map := Game.night_map
	var was_mode := Game.mode
	Game.night_map = "fontanova"
	Game.mode = Game.Mode.NIGHT
	check(is_equal_approx(Game.night_length(), 720.0), "a night there lasts twelve minutes")
	# What the map holds.
	var scene: Node = (load("res://maps/fontanova.tscn") as PackedScene).instantiate()
	var pieces := scene.find_children("*", "Node3D", true, false).filter(func(p: Node) -> bool: return p is MapFonta)
	var kinds := {}
	var gods := {}
	for p: MapFonta in pieces:
		kinds[p.kind] = int(kinds.get(p.kind, 0)) + 1
		if p.kind in ["god_statue", "fallen_god", "god_head", "stele"]:
			gods[p.variant] = true
	check(kinds.get("sailboat", 0) == 1 and kinds.get("rope_bridge", 0) == 2 and kinds.get("grotto", 0) == 1 and kinds.get("temple", 0) == 1, "a beached sailboat, two rope bridges, a grotto and the god's temple")
	check(gods.size() == FontaBuilder.GODS.size() and kinds.get("horizon_isle", 0) >= 4, "every god of the archipelago is shown somewhere, and the other islands stand on the horizon")
	check(kinds.get("flora", 0) == 1 and kinds.get("mesa", 0) >= 8 and kinds.get("terraces", 0) == 2 and kinds.get("sacred_stair", 0) == 1 and kinds.get("god_altar", 0) == 4,
		"the island is planted from its land, has its crags and terraces, the Sacred Way's stair, and an altar for each god")
	scene.free()
	# The flora moves in the wind, harder on a windy night.
	check((FontaFlora.tree_mesh("olive") as ArrayMesh).surface_get_material(0) == FontaFlora.tree_material(), "its trees are drawn to sway")
	FontaFlora.set_wind(1.0, Vector3(0, 0, 1))
	check(is_equal_approx(float(FontaFlora.tree_material().get_shader_parameter("gust")), 1.0) and is_equal_approx(float(FontaFlora.herb_material().get_shader_parameter("gust")), 1.0), "the wind bends trees and flowers alike")
	FontaFlora.set_wind(0.0, Vector3(1, 0, 0.3))
	# The island itself.
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var isle := World.new()
	space.add_child(isle)
	isle.setup(Game.Mode.NIGHT)
	isle.director.set_process(false)
	for z: Zombie in isle.zombies.duplicate(): z.release()
	var you := isle.player
	you.set_physics_process(false)
	await frames(2)
	var space_state := isle.get_world_3d().direct_space_state
	for z in [80.0, 86.0, 92.0]:
		var at := Vector3(14, 0, z)
		at.y = isle.ground_at(at) + 1.0
		var cross_hull := space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.LEFT * 7.0, at + Vector3.RIGHT * 7.0, 1))
		check(not cross_hull.is_empty() and is_equal_approx(float(cross_hull.position.y), at.y), "the Fontanova wreck blocks a waist-height crossing at %.0f" % z)
	var t := isle.terrain
	check(isle.map_id == "fontanova" and isle.isle_sea != null and not t.isle.is_empty() and Ambience.wanted(isle), "Fontanova loads, an island in its sea, with its night air")
	check(t.isle_depth(0, 160) > Terrain.ISLE_DROWN and t.isle_depth(160, 0) > Terrain.ISLE_DROWN and t.isle_depth(-160, -100) > Terrain.ISLE_DROWN, "deep sea all round it")
	check(t.isle_depth(0, 0) == 0.0 and t.isle_depth(0, -84) == 0.0 and t.height(0, -84) > 15.0, "dry land in the middle, the Acropolis high in the north")
	check(t.deep_water(0, 160) and not t.deep_water(0, 0), "nothing walks into the deep")
	check(t.isle_depth(2, 64) == 0.0 and t.is_walkable(2, 64), "you land on the beach, by the sailboat")
	check(is_equal_approx(isle.isle_sea.slow_at(Vector3(0, t.ground_height(0, 0), 0)), 1.0) and isle.isle_sea.slow_at(Vector3(0, t.ground_height(0, 160), 160)) <= IsleSea.SLOW + 0.001, "wading slows you, to %d%% out of your depth" % int(IsleSea.SLOW * 100))
	# Out of your depth: a moment to turn back, then the sea drowns you.
	you.global_position = Vector3(0, t.ground_height(0, 160), 160)
	var hp0 := you.hp
	you._tick_sea(IsleSea.GRACE * 0.5)
	check(is_equal_approx(you.hp, hp0), "a few seconds' grace out of your depth")
	you._tick_sea(IsleSea.GRACE)
	check(you.hp < hp0, "then the sea drowns you (%.0f)" % (hp0 - you.hp))
	you.global_position = Vector3(2, t.height(2, 64), 64)
	you._tick_sea(0.1)
	check(you._under_sea == 0.0, "back where you can stand, the count starts again")
	you.hp = you.max_hp()
	# Its planting is kept: the next world on this land (the title screen after a match, the next night)
	# reuses the same meshes rather than working the island out again.
	var herbs := isle.find_children("*", "MeshInstance3D", false, false).map(func(n: Node) -> Mesh: return (n as MeshInstance3D).mesh)
	var kept := FontaFlora._memo.values().any(func(k: Dictionary) -> bool: return (k["herbs"] as Array).size() > 20 and (k["herbs"] as Array).all(func(m: Mesh) -> bool: return herbs.has(m)) and (k["cliffs"] as Array).size() > 5 and (k["carpet"] as Array).size() > 20)
	check(kept, "the island's herbs, cliff faces and grass are kept for the next world, and this one shows them")
	# The rope bridges over the Ravine: decks across it, high over its floor.
	check(t.bridges().size() == 2, "two rope bridges")
	for d: Dictionary in t.bridges():
		var mid := (Vector2(d["a"]) + Vector2(d["b"])) * 0.5
		check(t.deck_y(d, 0.5) > t.ground_height(mid.x, mid.y) + 3.0 and Vector2(d["a"]).distance_to(d["b"]) > 8.0, "a bridge spans the Ravine, high over its floor (%.1f m)" % (t.deck_y(d, 0.5) - t.ground_height(mid.x, mid.y)))
		check(t.on_deck(mid.x, mid.y), "and can be walked")
		var on_it := Vector3(mid.x, t.deck_y(d, 0.5), mid.y)
		check(isle.isle_sea.slow_at(on_it) == 1.0 and not isle.isle_sea.too_deep(on_it), "up on it you are not in the sea, however far below the water is (%.1f m of it under the deck)" % maxf(0.0, isle.isle_sea.level - t.ground_height(mid.x, mid.y)))
	# Walking: as quick across a bridge as on dry ground.
	var walk := func(at: Vector3, toward: Vector3) -> float:
		you.global_position = at + Vector3.UP * 0.05
		you.velocity = Vector3.ZERO
		you.look_at(Vector3(toward.x, you.global_position.y, toward.z), Vector3.UP)
		you.yaw = you.rotation.y
		you.input_move = Vector2(0, -1)
		you.set_physics_process(true)
		for i in 40:
			await get_tree().physics_frame
		var quick := Vector2(you.velocity.x, you.velocity.z).length()
		you.set_physics_process(false)
		you.input_move = Vector2.ZERO
		return quick
	var dry := Vector3(0, t.ground_height(0, 20), 20)
	var on_land: float = await walk.call(dry, dry + Vector3(0, 0, -10))
	for d: Dictionary in t.bridges():
		var a3 := Vector3(Vector2(d["a"]).x, 0, Vector2(d["a"]).y)
		var b3 := Vector3(Vector2(d["b"]).x, 0, Vector2(d["b"]).y)
		var start := a3.lerp(b3, 0.35)
		start.y = t.deck_y(d, 0.35)
		var across: float = await walk.call(start, b3)
		check(on_land > 1.0 and across > on_land * 0.95, "crossing a bridge you walk as quick as on the land (%.1f m/s against %.1f), not wading" % [across, on_land])
	# The temple's steps: walked straight up, at the front and at either side, onto its floor.
	var court := t.ground_height(10, -78)
	for line: Array in [[Vector3(10, 0, -78), Vector3(0, 0, -1)], [Vector3(-10, 0, -78), Vector3(0, 0, -1)], [Vector3(-22, 0, -94), Vector3(1, 0, 0)], [Vector3(22, 0, -94), Vector3(-1, 0, 0)]]:
		var from: Vector3 = line[0]
		from.y = t.ground_height(from.x, from.z) + 0.05
		var heading: Vector3 = line[1]
		you.global_position = from
		you.velocity = Vector3.ZERO
		you.look_at(from + heading, Vector3.UP)
		you.yaw = you.rotation.y
		you.input_move = Vector2(0, -1)
		you.set_physics_process(true)
		var highest := from.y
		for i in 900:
			await get_tree().physics_frame
			if Vector2(you.global_position.x, you.global_position.z).distance_to(Vector2(0, -94)) < 16.0: # on the temple's footprint
				highest = maxf(highest, you.global_position.y)
			if highest > court + 0.9:
				break
		you.set_physics_process(false)
		you.input_move = Vector2.ZERO
		check(highest > court + 0.9, "the temple's steps walk straight up from %s onto its floor (%.1f m up), no wall in the way" % [from, highest - court])
	await _fonta_land(isle)
	await _fonta_rites(isle)
	await _fonta_mutants(isle)
	await _fonta_cult(isle)
	await _fonta_god(isle)
	await _fonta_ascendant(isle)
	space.queue_free()
	Game.night_map = was_map
	Game.mode = was_mode


func _port_vael() -> void:
	# Everywhere a place is listed, Port Vael is.
	check(Game.MAPS.has("vael") and "vael" in Game.VERSUS_MAPS and "vael" in Board.MAPS, "Port Vael can be chosen for the night and for versus, and has its boards")
	check(Places.ORDER.has("vael") and Places.ALL["vael"]["tips"].size() == 3 and str(Places.ALL["vael"]["lore"]).length() > 80, "it has its page, its lore and its tips")
	check(WorldAtlas.SPOTS.has("vael") and WorldAtlas.LINKS.has(["mesenlla", "vael", false]), "the atlas road from Mesenlla leads to Port Vael")
	check(PlacePicture.of("vael") != null and Icons.exists("map_vael"), "its loading view and its icon")
	check(Sfx.MUSIC_SETS.has("vael") and (Sfx.MUSIC_SETS["vael"] as Array).all(func(n: String) -> bool: return ResourceLoader.exists("res://assets/music/%s.ogg" % n)), "its own music, night, hunted and dawn")
	check(Director.DAWN_SOUNDS.get("vael", "") == "dawn_vael" and Sfx.NAMES.has("dawn_vael"), "and its own sound at dawn")
	# The Sunken Crown's own title tour is kept, and its menu theme stays in the game.
	check(ResourceLoader.exists("res://assets/music/menu_vael.ogg") and World.MENU_TOUR_VAEL.size() >= 6 and World.MENU_TOUR_VAEL.all(func(p: Array) -> bool: return absf(p[0].x) < 110.0 and absf(p[0].z) < 110.0), "The Sunken Crown's tour of Port Vael and its theme are kept")
	# The tide's clock.
	check(is_equal_approx(MistTide.level_at(0.0), MistTide.LOW_Y) and not MistTide.is_high_at(10.0), "the night begins at low tide")
	check(MistTide.is_high_at(MistTide.TURN + 1.0) and is_equal_approx(MistTide.level_at(MistTide.TURN + MistTide.RISE), MistTide.HIGH_Y), "after %d s it comes in, taking %d s" % [int(MistTide.TURN), int(MistTide.RISE)])
	check(MistTide.level_at(MistTide.TURN + MistTide.RISE * 0.5) > MistTide.LOW_Y and MistTide.level_at(MistTide.TURN + MistTide.RISE * 0.5) < MistTide.HIGH_Y, "rising in between")
	check(not MistTide.is_high_at(MistTide.TURN * 2.0 + 1.0) and is_equal_approx(MistTide.turns_in(10.0), MistTide.TURN - 10.0), "and turns again every %d s" % int(MistTide.TURN))
	check(MistTide.ebb(0.0) == 0 and MistTide.ebb(MistTide.TURN * 2.0 + 1.0) == 1 and MistTide.ebb(MistTide.TURN * 4.0 + 1.0) == 2, "each low tide counted")
	# The map itself.
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var was_map := Game.night_map
	var was_mode := Game.mode
	Game.night_map = "vael"
	Game.mode = Game.Mode.NIGHT
	var vael := World.new()
	space.add_child(vael)
	vael.setup(Game.Mode.NIGHT)
	vael.director.set_process(false)
	for z: Zombie in vael.zombies.duplicate(): z.release()
	var you := vael.player
	you.set_physics_process(false)
	check(vael.map_id == "vael" and vael.tide != null, "Port Vael loads, with its tide")
	var t := vael.terrain
	await get_tree().physics_frame
	var lighthouse_hit := vael.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(Vector3(84, 2.7, 63), Vector3(84, 2.7, 70), 1))
	check(not lighthouse_hit.is_empty() and (lighthouse_hit["position"] as Vector3).z < 67.0, "the lighthouse plinth stops characters on approach")
	var road_end := Vector3(13, 0, -84)
	var road_route := vael.grid.route(Vector3(0, 0, -53), road_end)
	check(road_route.size() > 1 and Vector2(road_route[-1].x - road_end.x, road_route[-1].z - road_end.z).length() < 2.5, "the market is linked to the lower end of Valley Road")
	await _vael_pass(vael)
	var saved_quality := Game.quality
	var budget := vael.director.target_population()
	for quality in 3:
		Game.quality = quality
		check(vael.director.target_population() == budget, "Vael enemy pressure is identical at graphics preset %d" % quality)
	Game.quality = saved_quality
	you.global_position = Vector3(15, vael.ground_at(Vector3(15, 0, -53)), -53)
	for i in 6:
		vael.vael_sites.maintain_pressure("drowned_sailor", 6, 2.5)
	check(vael.count_living() > 0 and vael.vael_sites._has_contact(you), "a player waiting by Vael's market gets a reachable enemy")
	for z: Zombie in vael.zombies.duplicate(): z.release()
	check(t.height(40, -18) > 2.4 and t.height(40, -22) > 3.7, "the town terraces grade up from the Quay without a moat")
	check(absf(t.height(0, -5) - 2.2) < 0.15 and t.height(0, -55) > 4.5, "the quay and the town above it")
	check(t.height(0, 40) < MistTide.HIGH_Y - 0.3 and t.height(0, 40) > MistTide.LOW_Y + 0.2, "the flats between low and high water")
	check(t.deep_water(0, 104) and not t.is_walkable(0, 104) and t.is_walkable(0, 40), "the open sea beyond them is no place to walk")
	# Out of the tide flats the Drowned climb by the stairs and slipways, never up the face of the
	# quay or the moles, which the path grid shuts wherever the ground rises too steeply.
	var face := 0
	var shut := 0
	for x in range(-78, 79):
		if [-55, -30, -12, 12, 30, 55].any(func(w: int) -> bool: return absi(x - w) <= 4):
			continue
		face += 1
		if vael.grid.astar.is_point_solid(vael.grid.to_cell(Vector3(x, 0, 7.0))):
			shut += 1
	check(vael.grid.fine_only and vael.grid.closed_steep > 0 and shut == face, "the face of the quay is shut to paths all along, but for its stairs and slipways (%d of %d m; %d steep cells)" % [shut, face, vael.grid.closed_steep])
	for trip: Array in [[Vector3(0, 0, 40), Vector3(0, 0, -6), "the quay"], [Vector3(-30, 0, 60), Vector3(0, 0, -55), "the market square"],
			[Vector3(60, 0, 40), Vector3(84, 0, 45), "the east mole"], [Vector3(-60, 0, 40), Vector3(-84, 0, 45), "the west mole"]]:
		var from: Vector3 = trip[0]
		var to: Vector3 = trip[1]
		var way := vael.grid.route(from, to)
		var steepest := 0.0
		for i in range(1, way.size()):
			var rise := absf(t.height(way[i].x, way[i].z) - t.height(way[i - 1].x, way[i - 1].z))
			steepest = maxf(steepest, rise / maxf(0.5, Vector2(way[i].x - way[i - 1].x, way[i].z - way[i - 1].z).length()))
		var reaches := way.size() > 1 and Vector2(way[-1].x - to.x, way[-1].z - to.z).length() < 2.5
		check(reaches and steepest < 0.95, "from the flats a path climbs to %s, by stairs or a slipway (%d points, steepest %.2f)" % [trip[2], way.size(), steepest])
	check(t.height(-84, 40) > MistTide.HIGH_Y + 0.8 and t.height(84, 40) > MistTide.HIGH_Y + 0.8, "the breakwaters stand out of the highest tide")
	await _vael_districts(vael)
	check(vael.tide.salvage().size() >= 4, "every wreck keeps a sea chest (%d)" % vael.tide.salvage().size())
	var flats := Vector3(0, t.height(0, 40), 40)
	# Low tide: dry flats, chests to open.
	vael.director.elapsed = 20.0
	vael.tide.level = MistTide.level_at(20.0)
	check(is_equal_approx(vael.tide.slow_at(flats), 1.0) and vael.tide.blind_for(flats) == 0.0, "at low tide the flats are dry")
	var chest: Dictionary = vael.tide.salvage()[0]
	var coins := Game.doubloons
	you.global_position = chest["at"]
	vael.tide._tick_salvage(20.0)
	check(Game.doubloons > coins and int(chest["taken"]) == MistTide.ebb(20.0), "you open a sea chest by walking up to it")
	coins = Game.doubloons
	vael.tide._tick_salvage(21.0)
	check(Game.doubloons == coins and not vael.tide.salvage_open(chest), "once each low tide")
	# High tide: wading, sea-mist, the Drowned quicker.
	var high_at := MistTide.TURN + MistTide.RISE + 2.0
	vael.director.elapsed = high_at
	vael.tide.level = MistTide.level_at(high_at)
	var deep := Vector3(0, t.height(0, 70), 70)
	check(vael.tide.slow_at(flats) < 1.0 and is_equal_approx(vael.tide.slow_at(deep), MistTide.SLOW) == (vael.tide.depth_at(deep) >= MistTide.SLOW_DEPTH), "at high tide wading slows you, to %d%% at its deepest" % roundi(MistTide.SLOW * 100.0))
	check(vael.tide.blind_for(deep) > 0.0 and vael.tide.blind_for(deep) <= 0.5 and vael.tide.blind_for(Vector3(0, 2.2, -5)) == 0.0, "and the sea-mist half blinds you in it, not on the quay")
	check(vael.tide.fog_scale() > 1.5, "and the fog over the harbour thickens")
	check(not vael.tide.salvage_open(chest) or (chest["at"] as Vector3).y > vael.tide.level, "a chest under the water can't be opened")
	check(vael.tide.status()["text"] == "High tide" and float(vael.tide.status()["turns_in"]) > 0.0, "the HUD shows the tide and when it turns")
	# The creatures.
	var ids := ["drowned_sailor", "barnacle_brute", "brine_hound", "lantern_jelly", "angler"]
	for id: String in ids:
		var d: Dictionary = ZombieDefs.ALL[id]
		check(SpawnRules.is_vael(d) and CodexPanel.enemy_group(id) == 5 and str(d.get("lore", "")).length() > 60 and Icons.exists(str(d["icon"])), "%s: of Vael, in the Codex with its lore and icon" % id)
		check(ZombieDefs.roams(id, 999.0, "vael") and not ZombieDefs.roams(id, 999.0, "village") and not ZombieDefs.roams(id, 999.0, "mesenlla"), "%s keeps to the coast" % id)
	check(not ZombieDefs.roams("normal", 999.0, "vael") and not ZombieDefs.roams("child_of_woods", 999.0, "vael"), "and nothing else walks in Port Vael")
	var at := Vector3(0, t.height(0, 20), 20)
	check(vael.spawn_zombie("drowned_sailor", at), "a Drowned Sailor comes up")
	var sailor: Zombie = vael.zombies.back()
	check(sailor.weapon_id in ["cutlass", "boarding_hook", "dagger"], "with a cutlass, a hook or a knife")
	sailor.state = Zombie.State.CHASE
	var quick := sailor._desired_speed()
	vael.director.elapsed = 20.0
	vael.tide.level = MistTide.LOW_Y
	check(is_equal_approx(quick / sailor._desired_speed(), MistTide.QUICKEN), "a quarter quicker while the tide is high")
	sailor.release()
	check(vael.spawn_zombie("barnacle_brute", at), "a Barnacle Brute")
	var brute: Zombie = vael.zombies.back()
	brute.rotation.y = 0.0
	var hp := brute.hp
	brute.take_damage(40.0, Vector3(0, 0, -1), 0.0, brute.centre())
	var front := hp - brute.hp
	hp = brute.hp
	brute.take_damage(40.0, Vector3(0, 0, 1), 0.0, brute.centre())
	check(is_equal_approx(front, 20.0) and is_equal_approx(hp - brute.hp, 40.0), "its crust takes half a blow from in front (%.0f), none from behind (%.0f)" % [front, hp - brute.hp])
	brute.release()
	check(vael.spawn_zombie("brine_hound", at), "a Brine Hound")
	var hound: Zombie = vael.zombies.back()
	check(hound._custom and hound._visual.has_node("Rig") and hound.mesenlla_mind != null and int(ZombieDefs.ALL["brine_hound"]["pack"]) == 3, "on its own body, hunting in packs")
	hound.release()
	check(vael.spawn_zombie("angler", at), "an Angler")
	var angler: Zombie = vael.zombies.back()
	check(angler.dormant and (angler._visual.get_node("Body") as Node3D).position.y < 0.0 and angler._visual.get_meta("buried", false), "lying buried, its lure out of the sand")
	angler._wake()
	check(not angler.dormant, "it bursts out when you come close")
	angler.release()
	check(vael.spawn_zombie("lantern_jelly", at), "a Lantern Jelly")
	var jelly: Zombie = vael.zombies.back()
	check(jelly._visual.has_node("Float/Bell/Lantern") and jelly._visual.has_node("Float/Bell/Threads/Thread0/Joint/Joint"), "a bell with its lantern and its threads")
	check(is_equal_approx(float(ZombieDefs.ALL["lantern_jelly"]["sting_stun"]), MistSeal.STING_STUN), "its sting stuns for as long as the Codex says")
	you.global_position = jelly.position + Vector3(1.0, 0, 0)
	you.frozen_left = 0.0
	you._status_immune = 0.0
	var life := you.hp
	var seal := MistSeal.create(vael, Vector3(jelly.position.x, t.height(jelly.position.x, jelly.position.z), jelly.position.z), float(ZombieDefs.ALL["lantern_jelly"]["sting_reach"]), 0.0, 0.05, 10.0, jelly.net_id, MistSeal.Style.STING)
	seal.strike()
	check(you.hp < life and is_equal_approx(you.frozen_left, MistSeal.STING_STUN) and not you.is_iced, "stung: hurt and stunned")
	seal.queue_free()
	jelly.release()
	you.frozen_left = 0.0
	# What the night brings: hounds in a pack, jellies on the high tide, Anglers buried on the shore.
	for z: Zombie in vael.zombies.duplicate(): z.release()
	you.global_position = Vector3(0, t.height(0, 30), 30)
	var d := vael.director
	d.elapsed = 400.0 # the tide is low at 400 s
	vael.tide.level = MistTide.level_at(400.0)
	d._next_rider = 0.0
	d._next_wyvern = 0.0
	d._next_ambush = 0.0
	d._tick_vael()
	check(vael.count_type("brine_hound") == int(ZombieDefs.ALL["brine_hound"]["pack"]), "Brine Hounds come up in a pack of %d" % vael.count_type("brine_hound"))
	check(vael.count_type("lantern_jelly") == 0, "no Lantern Jellies at low tide")
	var buried := vael.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "angler")
	check(buried.size() == 1 and buried[0].dormant and t.height(buried[0].position.x, buried[0].position.z) < MistTide.HIGH_Y + 0.4, "an Angler lies buried on the shore")
	d.elapsed = MistTide.TURN * 5.0 + MistTide.RISE + 1.0 # high
	vael.tide.level = MistTide.HIGH_Y
	d._next_wyvern = 0.0
	d._tick_vael()
	var jellies := vael.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "lantern_jelly")
	check(jellies.size() == Director.JELLIES_AT_ONCE and jellies.all(func(z: Zombie) -> bool: return vael.tide.flooded(z.position)), "the high tide brings Lantern Jellies in over the water")
	for z: Zombie in vael.zombies.duplicate(): z.release()
	await _vael_sky(vael)
	await _coastal_repairs(vael)
	await _kraken_finale(vael)
	space.queue_free()
	Game.night_map = was_map
	Game.mode = was_mode
	await get_tree().process_frame


## Valley Road's rockfall, the border mesh and the shared obstacle traversal.
func _vael_pass(vael: World) -> void:
	var terrain := vael.terrain
	var arch := Vector3(10.5, 0, -92)
	var face := vael.ground_at(arch) + 1.0
	var space := vael.get_world_3d().direct_space_state
	var a := Vector3(arch.x, face, -90)
	var b := Vector3(arch.x, face, -95)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	check(not hit.is_empty() and (hit["position"] as Vector3).z > -91.8, "the outer boulders are solid at their visible front face")
	check(not vael.vael_sites.accessible(Vector3(13, 0, -98.5)) and terrain.slope(13, -98.5) > Terrain.STEEP, "the slope behind the rockfall is too steep for paths")
	check(terrain.coast_scenery_height(38, -119) > 42.0, "the Mesenlla skyline rises steeply beyond the playable coast")
	var edge := float(terrain.half_extent)
	var north: PackedVector3Array = terrain.skirt_mesh(0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var seam_samples := 0
	var seam_clear := true
	for v: Vector3 in north:
		if v.z == -edge:
			seam_samples += 1
			seam_clear = seam_clear and is_equal_approx(v.y, terrain.ground_height(v.x, v.z))
	check(seam_samples >= terrain.vertices_per_side and seam_clear, "northern scenery meets the playable terrain at the exact seam")
	var you := vael.player
	var original := you.global_position
	var facing := you.rotation
	you.global_position = Vector3(arch.x, vael.ground_at(a) + 0.08, -89.6)
	you.rotation.y = 0.0
	you.velocity = Vector3.ZERO
	you.input_move = Vector2(0, -1)
	you.set_physics_process(true)
	for i in 110:
		if you.is_on_floor():
			you.input_jump = true
		await get_tree().physics_frame
	check(you.global_position.z > -92.0, "a player running and jumping stops at the rockfall")
	you.set_physics_process(false)
	you.input_move = Vector2.ZERO
	you.input_jump = false
	you.velocity = Vector3.ZERO
	# The low cargo on the quay is part of the map. The lane around the cargo stays open.
	var floor_y := vael.ground_at(Vector3(5, 0, 3.7))
	you.global_position = Vector3(5, floor_y, -2.5)
	var started := vael.spawn_zombie("drowned_sailor", Vector3(3.93, floor_y, 2.69))
	check(started, "a Drowned Sailor can start on the quayside of the cargo")
	if started:
		var sailor: Zombie = vael.zombies.back()
		sailor.rotation.y = PI
		sailor._flank = Vector3.ZERO
		sailor._start_chase(you.global_position)
		sailor._sees = true
		sailor._think = 999.0
		sailor._hop_cd = 0.0
		var vaulted := false
		for i in 150:
			await get_tree().physics_frame
			vaulted = vaulted or (sailor._airborne and sailor.global_position.y > floor_y + 0.65)
			if vaulted and not sailor._airborne and sailor.global_position.z < 1.0:
				break
		check(vaulted and sailor.global_position.z < 1.0, "a Drowned Sailor vaults the quay's cargo and lands across it")
		sailor.release()
	var old_auto_jump := Game.auto_jump
	you.global_position = Vector3(5, floor_y + 0.10, 5.7)
	you.rotation.y = 0.0
	you.velocity = Vector3.ZERO
	Game.auto_jump = true
	you.input_move = Vector2(0, -1)
	you.set_physics_process(true)
	var airborne := false
	for i in 99:
		await get_tree().physics_frame
		airborne = airborne or you.global_position.y > floor_y + 0.65
		if airborne and you.is_on_floor() and you.global_position.z < 0.0:
			break
	check(airborne and you.global_position.z < 0.0 and you.is_on_floor(), "player auto-jump carries the player over the quay's cargo")
	you.set_physics_process(false)
	you.input_move = Vector2.ZERO
	you.velocity = Vector3.ZERO
	you.rotation = facing
	you.global_position = original
	Game.auto_jump = old_auto_jump


## The Port Vael districts, supply racks, and routes through the quay and its buildings.
func _vael_districts(vael: World) -> void:
	var sites := vael.vael_sites
	var spawn_failures := 0
	var you := vael.player
	var start := you.global_position
	for z: float in [-8.0, -50.0, -86.0, 30.0]:
		var at := Vector3(0, 0, z)
		at.y = vael.ground_at(at)
		you.global_position = at
		for i in 8:
			var found := sites.enemy_site()
			if found == Vector3.INF or not sites.accessible(found) or found.distance_to(you.global_position) < 16.0:
				spawn_failures += 1
	check(spawn_failures == 0, "enemy spawns find connected, unoccupied approaches from the coast, market and back lanes")
	check(vael.vael_approaches.size() >= 30 and vael.vael_approaches.all(sites.accessible), "all marked enemy approaches are walkable and connected")
	check(vael.loot_spots.size() >= 60 and vael.loot_spots.all(sites.accessible), "all marked supplies can be reached, including those inside buildings")
	var highest_floor := -INF
	for x in range(-56, -40):
		for z in range(-16, -8):
			highest_floor = maxf(highest_floor, vael.terrain.height(x + 0.5, z + 0.5))
	check(highest_floor <= 2.25, "the west steps stay clear of the Ropewalk floor")
	var roads := [
		[Vector3(-74, 0, -4), Vector3(-89, 0, -52), "Gullwatch"],
		[Vector3(-89, 0, -52), Vector3(-78, 0, -52), "Gullwatch's road to Market Row"],
		[Vector3(80, 0, -4), Vector3(87, 0, -54), "East Headland"],
		[Vector3(86, 0, -48), Vector3(77.5, 0, -83.9), "Pilgrims' Garden"],
		[Vector3(77.5, 0, -83.9), Vector3(49, 0, -71), "the garden's return route to town"],
	]
	for road: Array in roads:
		var route := vael.grid.astar.get_id_path(vael.grid.to_cell(road[0]), vael.grid.to_cell(road[1]))
		check(route.size() >= 2, "a connected route for players and mobs to %s" % road[2])
	# Check physics as well as the grid, since a route can still hit a model or turn too sharply.
	you.global_position = Vector3(0, 5, -49)
	for trip: Array in [
			[Vector3(-12, 0, 17), Vector3(-12, 0, 2), "the western slipway"],
			[Vector3(12, 0, 17), Vector3(12, 0, 2), "the eastern slipway"],
			[Vector3(-70, 0, 34), Vector3(-84, 0, 34), "the West Mole landing"],
			[Vector3(70, 0, 34), Vector3(84, 0, 34), "the East Mole landing"],
			[Vector3(-51.5, 0, -6), Vector3(-39, 0, -12), "both Ropewalk doors"],
			[Vector3(40, 0, -69), Vector3(40, 0, -82), "the Harbourmaster's House"],
		]:
		var at: Vector3 = trip[0]
		at.y = vael.ground_at(at)
		if not vael.spawn_zombie("drowned_sailor", at):
			check(false, "spawn a Drowned Sailor for %s" % trip[2])
			continue
		var sailor: Zombie = vael.zombies.back()
		sailor._think = 999.0
		sailor.state = Zombie.State.INVESTIGATE
		sailor._set_goal(trip[1])
		for i in 570:
			await get_tree().physics_frame
			if sailor._arrived():
				break
		check(sailor._arrived(), "a Drowned Sailor walks through %s" % trip[2])
		sailor.release()
	you.global_position = start
	check(vael.cache_spots.all(func(at: Vector3) -> bool: return not sites.can_stock(at + Vector3(0.4, 0, 0), false)), "ordinary loot stays out of the supply racks")
	var old_pickups := vael.pickups.duplicate()
	vael.director._tick_caches()
	var caches := vael.pickups.filter(func(item: Pickup) -> bool: return sites.holds_supplies(item.global_position))
	check(caches.size() == 4 and caches.all(func(item: Pickup) -> bool: return is_inf(item.life)), "exploration keeps a reward waiting at each of the four supply racks")
	for item: Pickup in caches:
		if not old_pickups.has(item):
			vael.remove_pickup(item)
	vael.director._cache_due.clear()
	vael.director._cache_look = 0.0


## Stage 3 of The Sunken Crown: the drowned court of Port Vael, the Hollow Sovereign and his crown.
func _drowned_court() -> void:
	var court := ["siren", "press_gang", "tide_witch", "harbourmaster", "lighthouse_keeper", "kraken_arm", "hollow_sovereign"]
	for id: String in court:
		var d: Dictionary = ZombieDefs.ALL[id]
		check(SpawnRules.is_vael(d) and VaelMind.handles(id) and str(d.get("lore", "")).length() > 60 and Icons.exists(str(d["icon"]).get_slice("+", 0)), "%s: of Vael, with its own mind, lore and icon" % id)
		check(CodexPanel.enemy_group(id) == (9 if id == "hollow_sovereign" else 5), "%s in the Codex with the drowned of Vael%s" % [id, " (with the bosses)" if id == "hollow_sovereign" else ""])
		var voices: Array = [Zombie.MESENLLA_VOICES.get(id, ""), Zombie.MESENLLA_HURT.get(id, ""), Zombie.MESENLLA_DEATHS.get(id, "")]
		check(voices.all(func(v: String) -> bool: return v != "" and Sfx.NAMES.has(v) and Net.SOUNDS.has(v) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % v)), "%s has a voice, a hurt and a death of its own" % id)
	var wanders := func(id: String) -> bool: return ZombieDefs.roams(id, 999.0, "vael") and float(ZombieDefs.ALL[id]["weight"]) > 0.0
	check(wanders.call("tide_witch") and court.filter(func(id: String) -> bool: return id != "tide_witch").all(func(id: String) -> bool: return not wanders.call(id)), "Tide Witches roam; Sirens, the Press Gang and the court come when the night sends them")
	check(["harbourmaster", "lighthouse_keeper", "kraken_arm"].all(func(id: String) -> bool: return ZombieDefs.ALL[id].get("miniboss", false)) and ZombieDefs.ALL["hollow_sovereign"].get("vael_boss", false), "three of the court are minibosses, and the Hollow Sovereign the boss")
	check(Director.BOSS_CARDS.has("hollow_sovereign") and Sfx.NAMES.has("boss_bells_sovereign") and ResourceLoader.exists("res://assets/sounds/boss_bells_sovereign.ogg"), "he enters with his own card and bells")
	check(Net.ANIMS.size() <= 64 and ["m_sting", "m_song", "m_rise", "m_sink", "Throw", "WindUp", "Raise"].all(func(a: String) -> bool: return Net.ANIMS.has(a)), "every phone is sent what they are doing (%d states)" % Net.ANIMS.size())
	check(MistSeal.Style.NET == 7 and MistSeal.Style.CROWN == 13 and MistSeal.Style.INK == 17 and MistSeal.LOOKS.size() == MistSeal.Style.size(), "the new rings come after the old on the wire, each with its look")
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var was_map := Game.night_map
	var was_mode := Game.mode
	Game.night_map = "vael"
	Game.mode = Game.Mode.NIGHT
	var vael := World.new()
	space.add_child(vael)
	vael.setup(Game.Mode.NIGHT)
	vael.director.running = false
	for z: Zombie in vael.zombies.duplicate(): z.release()
	var you := vael.player
	you.set_physics_process(false)
	var t := vael.terrain
	var dt := 1.0 / 60.0
	var ready_you := func() -> void:
		you.frozen_left = 0.0
		you._status_immune = 0.0
		you.rooted_left = 0.0
		you.slowed_left = 0.0
		you.burn_time = 0.0
		you._drag_left = 0.0
		you._lure_left = 0.0
		you.velocity = Vector3.ZERO
		you.hp = you.max_hp()
		you.guard_left = 0.0
	var ground := func(x: float, z: float) -> Vector3: return Vector3(x, t.height(x, z), z)
	var strike := func(at: Vector3, reach: float, kind: int, source: Zombie, amount := 10.0) -> void:
		var seal := MistSeal.create(vael, at, reach, 0.0, 0.05, amount, source.net_id if source else -1, kind)
		seal.strike()
		seal.queue_free()
	vael.director.elapsed = 20.0
	vael.tide.level = MistTide.level_at(20.0)
	# The Siren: her song draws you in, a fifth of her health struck off breaks it.
	var siren_at: Vector3 = ground.call(0.0, 30.0)
	check(vael.spawn_zombie("siren", siren_at), "a Siren")
	var siren: Zombie = vael.zombies.back()
	check(siren._custom and siren._visual.has_node("Body/Torso/Head/Hair") and siren._visual.has_node("Tail0/Tail1/Tail2") and siren._visual.has_node("Song"), "on her own body: a woman's above, an eel's tail below, her song's rings")
	ready_you.call()
	you.global_position = ground.call(0.0, 30.0 + 10.0)
	siren.mesenlla_mind.phase = "song"
	siren.mesenlla_mind.left = VaelMind.SONG_TIME
	siren._current_anim = "m_song"
	siren.mesenlla_warning = false
	VaelMind.sing(vael)
	check(you.is_lured(), "while she sings, she draws you in from %d m" % int(you.global_position.distance_to(siren.position)))
	var was := you.global_position.distance_to(siren.position)
	for i in 30:
		VaelMind.sing(vael)
		you._physics_step(dt)
	check(was - you.global_position.distance_to(siren.position) > VaelMind.SONG_PULL * 0.3, "toward her, standing still (%.2f m in half a second)" % (was - you.global_position.distance_to(siren.position)))
	you.global_position = ground.call(0.0, 30.0 + VaelMind.SONG_REACH + 3.0)
	you._lure_left = 0.0
	VaelMind.sing(vael)
	check(not you.is_lured(), "but not from beyond %d m" % int(VaelMind.SONG_REACH))
	siren.mesenlla_mind._song_from = siren.hp
	siren.take_damage(siren.max_hp * VaelMind.SONG_BREAK + 1.0, Vector3(0, 0, -1), 0.0, siren.centre())
	siren.mesenlla_mind.tick(siren, you, you.global_position - siren.position, 10.0, dt)
	check(siren.mesenlla_mind.phase == "" and siren._current_anim != "m_song", "a fifth of her health struck off breaks her song")
	siren.mesenlla_mind.phase = "song"
	siren._current_anim = "m_song"
	siren.stun(1.0)
	check(siren.mesenlla_mind.phase == "", "and so does a stun")
	siren.release()
	# The Press Gang's net holds you where you stand.
	check(vael.spawn_zombie("press_gang", ground.call(4.0, 20.0)), "a Press Gang man")
	var press: Zombie = vael.zombies.back()
	check(press.weapon_id == "boarding_hook" and press._parts.size() >= 3, "dressed for the work, a boarding hook in hand")
	ready_you.call()
	you.global_position = ground.call(0.0, 20.0)
	strike.call(you.global_position, VaelMind.NET_RADIUS, MistSeal.Style.NET, press)
	check(is_equal_approx(you.rooted_left, VaelMind.NET_HOLD), "caught in his net, you cannot move for %.1f s" % VaelMind.NET_HOLD)
	var stood := you.global_position
	press.set_physics_process(false)
	you.input_move = Vector2(0, -1)
	you.set_physics_process(true)
	await frames(20)
	you.set_physics_process(false)
	you.input_move = Vector2.ZERO
	check(Vector2(you.global_position.x - stood.x, you.global_position.z - stood.z).length() < 0.05, "however you try to walk")
	press.release()
	# The Tide Witch: a line of waves, and the drowned out of the high tide.
	check(vael.spawn_zombie("tide_witch", ground.call(0.0, 12.0)), "a Tide Witch")
	var witch: Zombie = vael.zombies.back()
	ready_you.call()
	you.global_position = ground.call(0.0, 26.0)
	var seals := vael.mist_seals.size()
	(witch.mesenlla_mind as VaelMind)._undertow(witch, you, VaelMind.WAVES, VaelMind.WAVE_RADIUS, VaelMind.WAVE_POWER)
	check(vael.mist_seals.size() - seals == VaelMind.WAVES, "%d waves roll at you in a line" % (vael.mist_seals.size() - seals))
	for seal: MistSeal in vael.mist_seals.duplicate(): seal.queue_free()
	strike.call(you.global_position, VaelMind.WAVE_RADIUS, MistSeal.Style.WAVE, witch)
	check(you.velocity.z > VaelMind.WAVE_KNOCK * 0.8 and is_equal_approx(you.slowed_left, VaelMind.WAVE_SLOW), "a wave throws you back, away from her, and slows you for %d s" % int(VaelMind.WAVE_SLOW))
	vael.director.elapsed = MistTide.TURN + MistTide.RISE + 2.0
	vael.tide.level = MistTide.HIGH_Y
	var sailors := vael.count_type("drowned_sailor")
	you.global_position = ground.call(0.0, 50.0)
	(witch.mesenlla_mind as VaelMind)._raise_drowned(witch, you)
	check(vael.count_type("drowned_sailor") - sailors == VaelMind.RAISE_COUNT, "at high tide she raises %d Drowned Sailors out of the water" % (vael.count_type("drowned_sailor") - sailors))
	for z: Zombie in vael.zombies.duplicate(): z.release()
	vael.director.elapsed = 20.0
	vael.tide.level = MistTide.level_at(20.0)
	# The Harbourmaster's hook drags you to him; at half health his bell brings a Press Gang.
	check(vael.spawn_zombie("harbourmaster", ground.call(0.0, 12.0)), "the Harbourmaster")
	var harbour: Zombie = vael.zombies.back()
	check(harbour.named_bar() and harbour.is_miniboss() and not harbour.draggable() and is_equal_approx(harbour.max_hp, 700.0 * Game.enemy_health()), "a named foe, too big to drag, %d health" % int(harbour.max_hp))
	ready_you.call()
	you.global_position = ground.call(0.0, 26.0)
	strike.call(you.global_position, VaelMind.HOOK_RADIUS, MistSeal.Style.HOOK, harbour)
	check(you.is_dragged() and is_equal_approx(you.frozen_left, VaelMind.HOOK_STUN), "his hook catches you")
	harbour.set_physics_process(false)
	you.set_physics_process(true)
	await frames(90)
	you.set_physics_process(false)
	var hauled := Vector2(you.global_position.x - harbour.position.x, you.global_position.z - harbour.position.z).length()
	check(hauled < VaelMind.HOOK_STOP + 0.8 and not you.is_dragged(), "and hauls you to his feet (%.1f m off)" % hauled)
	harbour.set_physics_process(true)
	harbour.hp = harbour.max_hp * 0.45
	var gangs := vael.count_type("press_gang")
	for i in 80:
		harbour.mesenlla_mind.tick(harbour, you, you.global_position - harbour.position, 6.0, 1.0 / 30.0)
	check(vael.count_type("press_gang") - gangs == VaelMind.BELL_GANG, "below half health he rings his bell and a Press Gang answers (%d)" % (vael.count_type("press_gang") - gangs))
	for z: Zombie in vael.zombies.duplicate(): z.release()
	# The Lighthouse Keeper: oil lamps that set you alight; his great lamp dazzles whoever looks at it.
	check(vael.spawn_zombie("lighthouse_keeper", ground.call(0.0, 12.0)), "the Mad Lighthouse Keeper")
	var keeper: Zombie = vael.zombies.back()
	check(keeper._court_light != null, "his great lamp lit on his back")
	ready_you.call()
	you.global_position = ground.call(0.0, 20.0)
	strike.call(you.global_position, VaelMind.LAMP_RADIUS, MistSeal.Style.LAMP, keeper)
	check(you.burn_time > 0.0, "his lamps set you alight")
	ready_you.call()
	you.global_position = ground.call(0.0, 18.0)
	you.rotation.y = 0.0 # looking toward -Z: at him
	you.camera.rotation = Vector3.ZERO
	strike.call(keeper.position, VaelMind.FLASH_REACH, MistSeal.Style.FLASH, keeper, 0.0)
	check(is_equal_approx(you.frozen_left, VaelMind.FLASH_STUN), "looking at him as the lamp blazes, you are dazzled for %.1f s" % VaelMind.FLASH_STUN)
	ready_you.call()
	you.rotation.y = PI # back turned
	strike.call(keeper.position, VaelMind.FLASH_REACH, MistSeal.Style.FLASH, keeper, 0.0)
	check(you.frozen_left == 0.0 and you.hp == you.max_hp(), "with your back to it, nothing")
	you.rotation.y = 0.0
	keeper.release()
	# The Kraken's arms: up out of the flooded flats at high tide, back under when it goes out.
	vael.director.elapsed = MistTide.TURN * 3.0 + MistTide.RISE + 2.0
	vael.tide.level = MistTide.HIGH_Y
	you.global_position = ground.call(-10.0, 40.0)
	var arms := vael.raise_kraken()
	check(arms >= 3 and vael.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "kraken_arm").all(func(z: Zombie) -> bool: return vael.tide.flooded(z.position)), "the Kraken's arms rise out of the flooded flats round you (%d)" % arms)
	var arm: Zombie = vael.zombies.back()
	check(arm._visual.has_node("Arm/Seg0/Seg1/Seg2") and arm.named_bar(), "each a great arm of twelve joints, named")
	var was_at := arm.position
	arm.take_damage(30.0, Vector3(1, 0, 0), 8.0, arm.centre())
	for i in 10:
		arm._physics_process(dt)
	check(arm.position.distance_to(was_at) < 0.05, "rooted in the sea floor: no blow moves it")
	ready_you.call()
	strike.call(you.global_position, VaelMind.KRAKEN_RADIUS, MistSeal.Style.SLAM, arm)
	check(is_equal_approx(you.frozen_left, VaelMind.KRAKEN_STUN), "its slam stuns")
	vael.director.elapsed = MistTide.TURN * 4.0 + MistTide.RISE + 2.0 # the tide is out
	vael.tide.level = MistTide.LOW_Y
	arm.mesenlla_mind.phase = ""
	for i in int((VaelMind.SINK_TIME + 0.5) * 30.0):
		if arm.active:
			arm.mesenlla_mind.tick(arm, you, you.global_position - arm.position, 8.0, 1.0 / 30.0)
	check(not arm.active, "when the tide goes out, it sinks back into the sea")
	for z: Zombie in vael.zombies.duplicate(): z.release()
	# The Hollow Sovereign: his decrees call the tide in and raise his court; the crown falls with him.
	check(vael.director.requires_regent(), "the night at Port Vael ends only when he falls")
	vael.director.elapsed = 40.0 # low tide
	vael.tide.level = MistTide.level_at(40.0)
	check(vael.spawn_zombie("hollow_sovereign", ground.call(0.0, 44.0)), "the Hollow Sovereign rises")
	var king: Zombie = vael.zombies.back()
	check(king.is_boss() and king.named_bar() and king._parts.size() >= 6, "the boss, in his robes and his crown")
	ready_you.call()
	you.global_position = ground.call(0.0, 30.0)
	sailors = vael.count_type("drowned_sailor")
	king.hp = king.max_hp * 0.6
	for i in 50:
		king.mesenlla_mind.tick(king, you, you.global_position - king.position, 14.0, 1.0 / 30.0)
	check(vael.tide.surging() and vael.tide.high() and vael.count_type("drowned_sailor") - sailors == VaelMind.COURT, "at his decree the tide comes in out of its turn, and %d of his court rise" % (vael.count_type("drowned_sailor") - sailors))
	check(is_equal_approx(vael.tide.surge_until - vael.tide.surge_from, VaelMind.SURGE) and vael.tide.level_now(vael.director.elapsed + MistTide.RISE) > MistTide.HIGH_Y - 0.05, "for %d s" % int(VaelMind.SURGE))
	king.hp = king.max_hp * 0.45
	king._sees = true
	(king.mesenlla_mind as VaelMind)._cooldown_c = 0.0
	king.mesenlla_mind.phase = ""
	king.mesenlla_mind.tick(king, you, you.global_position - king.position, 14.0, 1.0 / 30.0)
	check(vael.mist_seals.any(func(m: MistSeal) -> bool: return m.style == MistSeal.Style.CROWN), "below half health, the crown's judgement")
	ready_you.call()
	strike.call(you.global_position, VaelMind.JUDGEMENT_RADIUS, MistSeal.Style.CROWN, king)
	check(is_equal_approx(you.frozen_left, VaelMind.JUDGEMENT_STUN), "which stuns where it falls")
	var crowns := func() -> int: return vael.pickups.filter(func(p: Pickup) -> bool: return p.item_id == PowerDefs.CROWN).size()
	king.take_damage(king.hp + 1.0, Vector3(0, 0, 1), 0.0, king.centre())
	check(crowns.call() == 1 and vael.director._mist_boss_defeated, "he falls, and the Sunken Crown with him")
	# The crown: worn until you fall.
	ready_you.call()
	var mult := you.damage_multiplier()
	you.activate_power(PowerDefs.CROWN)
	check(is_equal_approx(you.damage_multiplier() / mult, PowerDefs.CROWN_DAMAGE) and you.skin_bits() & 2 != 0, "wearing it you hit a quarter harder, and everyone sees it on you")
	you.hp = 50.0
	you._tick_powers(1.0)
	check(is_equal_approx(you.hp, 50.0 + PowerDefs.CROWN_REGEN), "and heal %d a second" % int(PowerDefs.CROWN_REGEN))
	you._tick_powers(600.0)
	check(you.has_power(PowerDefs.CROWN), "for as long as you stand")
	for p: Pickup in vael.pickups.duplicate(): vael.remove_pickup(p)
	you._kill()
	check(not you.has_power(PowerDefs.CROWN) and crowns.call() == 1, "fall, and it falls where you do")
	you.respawn(ground.call(0.0, 0.0))
	var picked := {}
	for i in 400:
		picked[PowerDefs.pick_potion("vael")] = true
	check(not picked.has(PowerDefs.CROWN), "it is never found lying about as a potion")
	# The night sends the court at its hours.
	for z: Zombie in vael.zombies.duplicate(): z.release()
	you.global_position = ground.call(-10.0, 30.0)
	var d := vael.director
	d.elapsed = Director.HARBOURMASTER_AT + 1.0
	vael.tide.level = MistTide.level_at(d.elapsed)
	d._tick_court()
	check(vael.count_type("harbourmaster") == 1, "around %d:00 the Harbourmaster climbs the quay stairs" % int(Director.HARBOURMASTER_AT / 60.0))
	d._tick_court()
	check(vael.count_type("harbourmaster") == 1, "once")
	d.elapsed = Director.KRAKEN_AT
	vael.tide.level = MistTide.HIGH_Y
	var clear_rings := 0
	for i in 16:
		var sites := vael.vael_sites.kraken_sites(World.KRAKEN_RING, VaelMind.ARMS)
		if sites.size() == VaelMind.ARMS and sites.all(vael.tide.flooded):
			clear_rings += 1
	check(clear_rings == 16, "the Kraken finds a whole flooded ring beside the pier and wrecks")
	d._tick_court()
	check(vael.count_type("kraken_arm") >= 3, "at the high tide after 4:30, the Kraken")
	d.elapsed = Director.KEEPER_AT + 1.0
	d._tick_court()
	check(vael.count_type("lighthouse_keeper") == 1 and vael.zombies.any(func(z: Zombie) -> bool: return z.type_id == "lighthouse_keeper" and z.position.x > 70.0), "and around %d:00 the Lighthouse Keeper, down the East Mole" % int(Director.KEEPER_AT / 60.0))
	for z: Zombie in vael.zombies.duplicate(): z.release()
	d._next_siren = 0.0
	d._next_press = 0.0
	d.elapsed = 400.0
	vael.tide.level = MistTide.level_at(400.0)
	d._tick_court()
	check(vael.count_type("siren") == 1 and vael.count_type("press_gang") == int(ZombieDefs.ALL["press_gang"]["pack"]), "Sirens come to the water's edge, and the Press Gang in threes")
	space.queue_free()
	Game.night_map = was_map
	Game.mode = was_mode
	await get_tree().process_frame


func _last_light() -> void:
	# The map, and how it is known.
	check(Game.MAPS.has("lantern_road") and Places.ALL.has("lantern_road") and Places.ORDER.has("lantern_road") and WorldAtlas.SPOTS.has("lantern_road") and Icons.exists("map_lantern_road"), "the Lantern Road is a map of its own, in the Places, on the atlas, with its icon")
	check(ResourceLoader.exists("res://maps/lantern_road.tscn") and Sfx.MUSIC_SETS.has("lantern") and (Sfx.MUSIC_SETS["lantern"] as Array).all(func(m: String) -> bool: return ResourceLoader.exists("res://assets/music/%s.ogg" % m)), "with its own music")
	var levi: Dictionary = ZombieDefs.ALL["leviathan"]
	check(levi.get("vael_boss", false) and VaelMind.handles("leviathan") and Icons.exists("leviathan") and str(levi.get("lore", "")).length() > 60 and CodexPanel.enemy_group("leviathan") == 9, "the Leviathan of the Mists: a boss of Vael, with its own mind, icon, lore and place in the Codex")
	var voices: Array = [Zombie.MESENLLA_VOICES.get("leviathan", ""), Zombie.MESENLLA_HURT.get("leviathan", ""), Zombie.MESENLLA_DEATHS.get("leviathan", ""), "leviathan_bite", "leviathan_rise", "waystation", "lighthouse_lit", "boss_bells_leviathan"]
	check(voices.all(func(v: String) -> bool: return v != "" and Sfx.NAMES.has(v) and Net.SOUNDS.has(v) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % v)), "it and the road have sounds of their own")
	check(Director.BOSS_CARDS.has("leviathan"), "it enters with its own card")
	check(Boons.ALL.size() >= Boons.OFFERED * 2 and Boons.ALL.values().all(func(b: Dictionary) -> bool: return Icons.exists(str(b["icon"]).get_slice("+", 0)) and str(b["desc"]).length() > 10), "the waystations' boons, each with an icon and words")
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var was_map := Game.night_map
	var was_mode := Game.mode
	Game.night_map = "lantern_road"
	Game.mode = Game.Mode.NIGHT
	var road := World.new()
	space.add_child(road)
	road.setup(Game.Mode.NIGHT)
	road.director.running = false
	for z: Zombie in road.zombies.duplicate(): z.release()
	var ll := road.last_light
	check(ll != null and ll.length > 300.0, "Last Light: the barge's course runs %d m" % int(ll.length if ll else 0.0))
	if ll == null:
		space.queue_free()
		Game.night_map = was_map
		Game.mode = was_mode
		return
	ll.set_physics_process(false)
	# The barge floats: every metre of its course, under it, beside it and just ahead of it, is under
	# the Lantern Road's sea, which never goes out, and none of it crosses the road.
	var dry := 0
	var worst := -9.0
	var d := 0.0
	while d < ll.length:
		var at := ll.path.sample_baked(d)
		var ahead := ll.path.sample_baked(minf(ll.length, d + 1.0))
		var dir := Vector3(ahead.x - at.x, 0, ahead.z - at.z).normalized()
		if dir == Vector3.ZERO:
			dir = Vector3.FORWARD
		var side := dir.cross(Vector3.UP)
		for off: Vector3 in [Vector3.ZERO, side * 2.1, -side * 2.1, dir * 4.0 + side * 2.1, dir * 4.0 - side * 2.1]:
			var g := road.terrain.height(at.x + off.x, at.z + off.z)
			worst = maxf(worst, g)
			if g > MistTide.HIGH_Y - 0.3:
				dry += 1
		d += 1.0
	check(road.tide.always_high and dry == 0, "the barge's whole course is water, never land (highest ground under it %.2f m, the sea %.2f m)" % [worst, MistTide.HIGH_Y])
	check(ll.way_at.size() == 3 and road.road_lanterns.size() >= 20 and road.lighthouse_top != Vector3.INF, "three waystations, %d road lanterns, and the lighthouse at the end" % road.road_lanterns.size())
	check(road.tide.level >= MistTide.HIGH_Y - 0.01, "the tide is in, and stays in")
	var you := road.player
	you.set_physics_process(false)
	var dt := 1.0 / 30.0
	var step := func(seconds: float) -> void:
		for i in int(seconds / dt):
			ll._physics_process(dt)
	var start := ll.barge_at()
	check(road.terrain.is_walkable(start.x + 5.4, start.z) or road.terrain.is_walkable(start.x - 5.4, start.z) or road.terrain.is_walkable(start.x, start.z), "the barge sets out beside the quay")
	# Walk with it, and it goes; leave it, and it stops.
	you.global_position = start + Vector3(-5.0, 0.6, 0)
	step.call(2.0)
	check(ll.moving and ll.progress > LastLight.BARGE_SPEED * 1.5, "with you beside it, the barge goes on (%.1f m in 2 s)" % ll.progress)
	you.global_position = ll.barge_at() + Vector3(-30.0, 0.6, 0)
	var was := ll.progress
	step.call(1.0)
	check(not ll.moving and is_equal_approx(ll.progress, was), "with nobody near it, it stops")
	# Out of its light, the tide drowns you after a few seconds' grace.
	you.global_position = ll.barge_at() + Vector3(-5.0, 0.6, 0)
	ll._out.clear()
	you.global_position = ll.barge_at() + Vector3(-30.0, 0.6, 0)
	you.hp = you.max_hp()
	step.call(LastLight.OUT_GRACE - 0.5)
	check(is_equal_approx(you.hp, you.max_hp()), "%d s out of the light before the tide takes you" % int(LastLight.OUT_GRACE))
	step.call(1.5)
	var lost := you.max_hp() - you.hp
	check(lost > LastLight.DROWN * 0.5 and lost < LastLight.DROWN * 1.6, "then %d health a second (%.1f lost)" % [int(LastLight.DROWN), lost])
	you.global_position = ll.barge_at() + Vector3(-5.0, 0.6, 0)
	you.hp = you.max_hp()
	step.call(1.0)
	check(is_equal_approx(you.hp, you.max_hp()) and ll.out_for(you) == 0.0, "back in the light, you are safe")
	# Something of the sea in the barge holds it.
	road.spawn_zombie("drowned_sailor", ll.barge_at() + Vector3(0, 0.5, 0))
	var sailor: Zombie = road.zombies.back()
	sailor.set_physics_process(false)
	sailor.position = ll.barge_at() + Vector3(0, 0.5, 0)
	was = ll.progress
	step.call(1.0)
	check(ll.held and not ll.moving and is_equal_approx(ll.progress, was), "a Drowned Sailor aboard holds the barge where it is")
	sailor.release()
	step.call(0.5)
	check(ll.moving, "throw it off, and it goes on")
	# The lanterns it passes light up.
	ll.progress = 40.0
	ll._place(0.0)
	you.global_position = ll.barge_at() + Vector3(-5.0, 0.6, 0)
	step.call(0.5)
	check(ll.lanterns_lit() >= 1, "it lights the road's lanterns as it passes (%d)" % ll.lanterns_lit())
	# The first waystation: healed, three boons, and the barge waits.
	ll.progress = ll.way_at[0] - 0.5
	ll._place(0.0)
	you.global_position = ll.barge_at() + Vector3(-5.0, 0.6, 0)
	you.hp = you.max_hp() * 0.3
	step.call(0.6)
	check(ll.docked == 0 and not ll.moving, "at a waystation the barge stops")
	check(you.hp >= you.max_hp() * (0.3 + LastLight.WAY_HEAL) - 1.0, "everyone there is healed %d%% of their health" % int(LastLight.WAY_HEAL * 100.0))
	check(ll.offer.size() == Boons.OFFERED and ll.offer == Boons.offer_for(you, 0), "and offered %d boons" % Boons.OFFERED)
	ll.choose("salt_ward") if ll.offer.has("salt_ward") else ll.choose(ll.offer[0])
	var took := you.boons[0] if not you.boons.is_empty() else ""
	check(took != "" and ll.offer.is_empty() and not Boons.offer_for(you, 1).has(took), "one is chosen (%s), and never offered again" % took)
	Boons.grant(you, "salt_ward")
	Boons.grant(you, "lamplighter")
	check(is_equal_approx(float(you.mods["damage_taken"]), 0.8) and is_equal_approx(float(you.mods["melee_damage"]), 1.2), "Salt Ward takes a fifth off every blow; Lamplighter's Fury adds a fifth to yours")
	step.call(0.2)
	check(ll.docked == -1 and road.count_type(LastLight.WAY_FOES[0][0]) == int(LastLight.WAY_FOES[0][1]), "once all have chosen it leaves, and a Press Gang waits on the road ahead")
	for z: Zombie in road.zombies.duplicate(): z.release()
	# Deep Lungs and the Lantern Bearer.
	Boons.grant(you, "deep_lungs")
	Boons.grant(you, "lantern_bearer")
	check(Boons.grace(you) == Boons.DEEP_GRACE and Boons.drown_share(you) == Boons.DEEP_SHARE and Boons.light_bonus(you) == Boons.BEARER_REACH, "Deep Lungs: %d s of grace and half the drowning; the Lantern Bearer: the light %d m further" % [int(Boons.DEEP_GRACE), int(Boons.BEARER_REACH)])
	you.global_position = ll.barge_at() + Vector3(-(LastLight.LIGHT_RADIUS + 2.0), 0.6, 0)
	you.hp = you.max_hp()
	step.call(1.0)
	check(ll.out_for(you) == 0.0, "so %d m from the barge is still in its light for them" % int(LastLight.LIGHT_RADIUS + 2.0))
	# The Isle of Lamps: the Leviathan rises.
	ll.progress = ll.length - 0.3
	ll.ways_done = ll.way_at.size()
	ll._place(0.0)
	you.global_position = ll.barge_at() + Vector3(-5.0, 0.6, 0)
	step.call(0.5)
	check(ll.arrived and road.count_type("leviathan") == 1, "at the Isle of Lamps the Leviathan rises from the sea")
	var beast: Zombie = road.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "leviathan").front()
	check(beast._custom and beast._visual.has_node("Body/Neck0") and beast.is_boss(), "a sea-serpent's neck of its own, and a boss")
	check(road.director.dawn_amount() < 0.5, "and it is still night")
	# It douses the barge's light.
	var mind: VaelMind = beast.mesenlla_mind
	mind.phase = ""
	mind._cooldown_d = 99.0
	mind._cooldown_e = 0.0
	mind._leviathan(beast, you, 0.01)
	check(ll.dim_left > 0.0 and is_equal_approx(ll.light_radius(), LastLight.DIM_RADIUS), "it spits the sea over the barge: the light shrinks to %d m for %d s" % [int(LastLight.DIM_RADIUS), int(LastLight.DIM_TIME)])
	# It sinks, and rises somewhere else with Drowned Sailors.
	var first := beast.position
	mind.phase = "sink"
	mind.left = 0.0
	mind._leviathan(beast, you, 0.01)
	check(beast.position.distance_to(first) > 3.0 and road.count_type("drowned_sailor") >= 1, "it dives and comes up elsewhere round the isle, with Drowned Sailors")
	# It falls, and the lighthouse burns: the dawn.
	road.director._mist_boss_defeated = true
	step.call(0.2)
	road.director.running = true
	var dawn := road.director.dawn_amount()
	road.director.running = false
	check(ll.lit and dawn >= 1.0, "when it falls, the lighthouse burns again, and that is the dawn")
	var counted := Game.lighthouses_lit
	Game.note_last_light()
	check(Game.lighthouses_lit == counted + 1, "and it is counted (%d)" % Game.lighthouses_lit)
	Game.lighthouses_lit = counted
	space.queue_free()
	Game.night_map = was_map
	Game.mode = was_mode
	await get_tree().process_frame


func _vael_weapons() -> void:
	var ids := ["cutlass", "boarding_hook", "harpoon", "flare_pistol", "anchor", "oar"]
	# The Sandbox lays out every weapon, potion and familiar: all of them inside the play area, now
	# that there are more weapons than fit in one row (they ran out past the edge of the yard).
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var was_mode := Game.mode
	Game.mode = Game.Mode.SANDBOX
	var yard := World.new()
	space.add_child(yard)
	yard.setup(Game.Mode.SANDBOX)
	yard.player.set_physics_process(false)
	var laid: Array[Dictionary] = yard._stand_items
	var weapons_laid := laid.filter(func(s: Dictionary) -> bool: return s["kind"] == Pickup.Kind.WEAPON).map(func(s: Dictionary) -> String: return s["id"])
	check(WeaponDefs.ALL.keys().filter(func(id: String) -> bool: return WeaponDefs.lies_around(id)).all(func(id: String) -> bool: return weapons_laid.has(id)), "the Sandbox lays out every weapon, the coast's too")
	check(laid.all(func(s: Dictionary) -> bool: return yard._inside_play(s["at"], 2.0)), "every one of them inside the yard (%d things)" % laid.size())
	var apart := true
	for i in laid.size():
		for j in range(i + 1, laid.size()):
			if (laid[i]["at"] as Vector3).distance_to(laid[j]["at"]) < 2.0:
				apart = false
	check(apart, "and none on top of another")
	space.queue_free()
	Game.mode = was_mode
	await get_tree().process_frame
	for id: String in ids:
		var d: Dictionary = WeaponDefs.ALL[id]
		check(WeaponDefs.lies_around(id) and SpawnRules.allows(d, "vael") and SpawnRules.allows(d, "lantern_road") and not SpawnRules.allows(d, "village") and SpawnRules.names(d) == "Vael", "%s lies about only on the coast of Vael" % id)
		check(WeaponDefs.mesh(id) != null and Icons.weapon(id) == id and ResourceLoader.exists("res://assets/icons/%s.png" % id), "%s has its own model and icon" % id)
		check(str(d.get("lore", "")).length() > 40 and not RegEx.create_from_string("\\d").search(str(d["lore"])), "%s has a story of its own, with no numbers in it" % id)
	check(WeaponDefs.category("anchor") == "two_handed" and WeaponDefs.category("oar") == "two_handed" and WeaponDefs.category("cutlass") == "melee" and WeaponDefs.category("boarding_hook") == "melee" and WeaponDefs.category("harpoon") == "ranged" and WeaponDefs.category("flare_pistol") == "ranged", "two melee, two ranged, two two-handed")
	for sound: String in ["cutlass_swing", "hook_swing", "hook_catch", "harpoon_throw", "harpoon_hit", "harpoon_reel", "flare_shot", "flare_burst", "anchor_heave", "anchor_slam", "oar_sweep"]:
		check(ResourceLoader.exists("res://assets/sounds/%s.ogg" % sound) and Sfx.NAMES.has(sound), "%s sound" % sound)
	for key: String in ["slam", "hook", "row"]:
		check(WeaponAnim.KEYS.has(key + "_a") and WeaponAnim.REST_DIRS.has(key), "a first-person %s" % key)
	check(BodyAnim.attack_for("anchor") == "Overhead" and BodyAnim.attack_for("boarding_hook") == "Thrust" and BodyAnim.attack_for("flare_pistol") == "Spellcast_Shoot" and BodyAnim.attack_for("harpoon") == "Throw", "and their moves as others see them")
	var codex := CodexPanel.new()
	add_child(codex)
	codex._list = VBoxContainer.new()
	codex.add_child(codex._list)
	codex._weapons()
	var texts := codex._list.find_children("*", "RichTextLabel", true, false).map(func(l: RichTextLabel) -> String: return l.get_parsed_text())
	var long := WeaponDefs.ALL.keys().filter(func(id: String) -> bool: return WeaponDefs.lies_around(id) and WeaponDefs.brief(id).length() > 60)
	check(long.is_empty(), "a weapon on the ground says what it does in a few words (%s)" % ", ".join(long))
	check(ids.all(func(id: String) -> bool: return texts.has(WeaponDefs.ALL[id]["desc"] + "\n" + WeaponDefs.ALL[id]["lore"])), "the Codex tells what each does and where it comes from")
	codex.queue_free()
	p.setup_class("infantry")
	p.global_position = Vector3(0, w.ground_at(Vector3(0, 0, 36)), 36)
	p.rotation = Vector3.ZERO
	p.camera.rotation = Vector3.ZERO
	var at_front := func(dist: float, kind := "normal") -> Zombie:
		w.spawn_zombie(kind, p.global_position + Vector3(0, 0, -dist))
		var zz: Zombie = w.zombies.back()
		zz.set_physics_process(false)
		zz.position = p.global_position + Vector3(0, 0, -dist)
		zz.hp = 5000.0
		zz.max_hp = 5000.0
		return zz
	# Cutlass: each kill quickens the swings, up to three times, fading 3 s after the last.
	p.slots = ["cutlass", null]
	p.current = 0
	p._equip()
	var cut: Dictionary = WeaponDefs.ALL["cutlass"]
	var base := p.attack_interval(cut)
	for i in 4:
		p._on_kill(at_front.call(30.0 + i))
	check(p._fervour == 3 and is_equal_approx(p.attack_interval(cut), base / (1.0 + 3 * 0.15)), "four kills with a Cutlass: three times quicker by 15%% (%.3f s a swing, from %.3f)" % [p.attack_interval(cut), base])
	check(p.readiness().any(func(r: Dictionary) -> bool: return r["key"] == "fervour" and r["have"] == 3), "the HUD shows it")
	for i in 200:
		p._process(1.0 / 60.0)
	check(p._fervour == 0 and is_equal_approx(p.attack_interval(cut), base), "and it fades a few seconds after the last kill")
	for zz: Zombie in w.zombies.duplicate(): zz.release()
	# Boarding Hook: drags one in about 1.6 m, staggered; a boss is only staggered.
	p.slots = ["boarding_hook", null]
	p._equip()
	var hooked: Zombie = at_front.call(2.8)
	p._do_melee_hit()
	check(hooked._stun > 0.2, "hooked, it is off balance")
	# Knock fades at 8 a second, so a knock of K carries a body about K / 8 metres.
	var pull := hooked._knock
	check(pull.z > 0.0 and absf(pull.length() / 8.0 - 1.6) < 0.05, "and dragged towards you, about 1.6 m (%.2f m)" % (pull.length() / 8.0))
	hooked.set_physics_process(true)
	var was := hooked.position.distance_to(p.global_position)
	for i in 20:
		await get_tree().physics_frame
	check(was - hooked.position.distance_to(p.global_position) > 0.8, "and it really comes")
	hooked.release()
	var big: Zombie = at_front.call(2.8)
	big.def = big.def.duplicate()
	big.def["mesenlla_boss"] = true # the village keeps no boss bodies: this one stands in for one
	p._do_melee_hit()
	check(not big.draggable() and big._knock.length() < 0.01 and big._stun == 0.0, "bosses resist the hook without stagger")
	big.release()
	# Whaler's Harpoon: pins what it strikes, lies where it lands, comes back when you walk over it.
	p.slots = ["harpoon", "sword"]
	p.current = 0
	p.own_ammo.clear()
	p._equip()
	var whale: Zombie = at_front.call(10.0)
	var arrows_before := p.arrows
	p._cooldown = 0.0
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	check(p.harpoon_out and p.arrows == arrows_before and p.slots[0] == null and p.weapon_id() == "sword", "thrown: its slot is left empty, you turn to your sword, and no arrows are spent")
	for i in 60:
		await get_tree().physics_frame
	check(whale.root_left > 1.5 and whale.hp < 5000.0, "it struck and pinned what it hit (%.1f s)" % whale.root_left)
	var lying: Node3D = w.harpoons.get(p.net_id(), null)
	check(lying != null and lying.global_position.distance_to(whale.position) < 2.0, "and lies by it")
	p._cooldown = 0.0
	var flying := w._projectiles.filter(func(q: Projectile) -> bool: return q.active).size()
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	check(w._projectiles.filter(func(q: Projectile) -> bool: return q.active).size() == flying, "with it out, there is nothing to throw")
	p.global_position = lying.global_position + Vector3(0.5, 0, 0)
	p._tick_harpoon(0.02)
	check(not p.harpoon_out and not w.harpoons.has(p.net_id()) and p.slots[0] == "harpoon" and p.weapon_id() == "sword", "walking over it takes it back into the slot it left")
	p.global_position = Vector3(0, w.ground_at(Vector3(0, 0, 36)), 36)
	whale.release()
	p.current = 0
	p._equip()
	p._cooldown = 0.0
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	for i in 90:
		await get_tree().physics_frame
	check(p.harpoon_out and w.harpoons.has(p.net_id()), "thrown at nothing, it lies on the ground")
	p._tick_harpoon(16.0)
	check(not p.harpoon_out and not w.harpoons.has(p.net_id()) and p.slots[0] == "harpoon" and p.weapon_id() == "sword", "and after 15 s it is back in its slot by itself")
	# Thrown with nothing else to hold, it comes back into your empty hands.
	p.slots[1] = null
	p.current = 0
	p._equip()
	p._cooldown = 0.0
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	check(p.harpoon_out and p.current == 0 and p.slots == [null, null], "with no other weapon you are left empty-handed")
	p._tick_harpoon(16.0)
	check(p.weapon_id() == "harpoon", "and it comes back into your empty hands")
	for i in 30:
		await get_tree().physics_frame
	# Both hands full when it comes back: it drops at your feet instead of vanishing.
	p.slots[1] = "sword"
	p.current = 0
	p._equip()
	p._cooldown = 0.0
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	for i in 90:
		await get_tree().physics_frame
	p.slots[0] = "mace"
	p.current = 0
	p._equip()
	var lying_round := w.pickups.size()
	p._tick_harpoon(16.0)
	var dropped := w.pickups.filter(func(q: Pickup) -> bool: return q.weapon_id == "harpoon" and q.global_position.distance_to(p.global_position) < 3.0)
	check(not p.harpoon_out and not p.slots.has("harpoon") and w.pickups.size() == lying_round + 1 and dropped.size() == 1, "with both hands full it lies at your feet")
	for item: Pickup in dropped: w.remove_pickup(item)
	# Flare Pistol: 6 flares a pistol; a flare burns all within 3 m and shows all within 7 m for 8 s.
	for item: Pickup in w.pickups.duplicate(): w.remove_pickup(item)
	p.slots = ["sword", null]
	p._equip()
	var gun := w.spawn_pickup_at(p.global_position + Vector3(0.6, 0, 0), Pickup.Kind.WEAPON, "flare_pistol")
	check(gun.throws() == 6, "a Flare Pistol found lying about brings 6 flares")
	w._scan_pickups_for(p)
	check(p.carries("flare_pistol") and p.ammo_of("flare_pistol") == 6, "picked up, 6 flares")
	p.current = p.slots.find("flare_pistol")
	p._equip()
	var near: Zombie = at_front.call(12.0)
	var side: Zombie = at_front.call(12.0)
	side.position += Vector3(2.0, 0, 0)
	var far_one: Zombie = at_front.call(12.0)
	far_one.position += Vector3(5.5, 0, 0)
	p.camera.rotation.x = -0.12
	p._cooldown = 0.0
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	check(p.ammo_of("flare_pistol") == 5, "a shot spends one flare")
	var flares := []
	for i in 90:
		await get_tree().physics_frame
		flares = w.find_children("Flare", "Flare", false, false)
		if not flares.is_empty():
			break
	check(flares.size() == 1, "the flare lands and burns")
	if flares.size() == 1:
		var f: Flare = flares[0]
		var burning := [near, side].filter(func(zz: Zombie) -> bool: return zz.burn_time > 0.0 and zz.position.distance_to(f.global_position) <= Flare.BURN_RADIUS + 0.8)
		check(not burning.is_empty(), "setting alight what is close by")
		for i in 40:
			await get_tree().process_frame
		check(far_one.position.distance_to(f.global_position) < Flare.REVEAL_RADIUS and far_one.revealed_left > 0.0, "and showing what stands in its light")
		f.queue_free()
	# Test a direct body hit separately from the ballistic shot that checks burning and reveal.
	var lodged_shot := w.spawn_player_arrow(p, near.centre() + Vector3.BACK, Vector3.FORWARD * 24.0, 0.0, 12.0, 0.0, 1.0)
	lodged_shot._hit_zombie(near, near.centre())
	var lodged := w.get_children().back() as Flare
	check(lodged != null and lodged._target == near, "a direct flare hit lodges in the enemy")
	if lodged:
		var hit_at := lodged.global_position
		near.position.x += 1.0
		lodged._process(0.01)
		check(is_equal_approx(lodged.global_position.x, hit_at.x + 1.0), "a lodged flare follows its living target")
		near.take_damage(10000.0, Vector3.ZERO, 0.0, near.centre())
		lodged._process(0.01)
		check(lodged._target == null and absf(lodged.global_position.y - w.ground_at(lodged.global_position)) < 0.15, "a lodged flare drops to the ground when its target dies")
		lodged.queue_free()
	for zz: Zombie in [near, side, far_one]: zz.release()
	p.own_ammo["flare_pistol"] = 1
	p._cooldown = 0.0
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	check(not p.carries("flare_pistol"), "the last flare fired, the pistol is gone")
	# Ship's Anchor: the slam shakes everything within 4.5 m, and you walk slower carrying it.
	p.slots = ["anchor", null]
	p.current = 0
	p._equip()
	check(p.can_use("anchor"), "an Infantry can wield it")
	var front: Zombie = at_front.call(1.8)
	var behind: Zombie = at_front.call(-3.0)
	p._do_melee_hit()
	check(front.hp < 5000.0, "the anchor's blow lands")
	check(behind.hp < 5000.0 and behind._stun > 0.3 and 5000.0 - behind.hp < (5000.0 - front.hp) * 0.75, "and the ground shakes behind you too: a share of the blow, staggered")
	for zz: Zombie in [front, behind]: zz.release()
	var slow_speed: float = p.weapon_def().get("burden", 1.0)
	check(is_equal_approx(slow_speed, 0.9), "carrying it, 90% speed")
	# Ferryman's Oar: wide, shoves far and slows.
	p.slots = ["oar", null]
	p._equip()
	var rowed: Zombie = at_front.call(2.2)
	p._do_melee_hit()
	check(rowed._slow > 0.5, "struck by the oar, it is slowed")
	rowed.release()
	p.setup_class("infantry")
	p.slots = ["sword", null]
	p._equip()


## The mutants of Fontanova: each one's tell, what lands and how to step out of it, what it leaves
## behind, and where the night puts them.
## Selvaria, the third island (DEC-022, docs/SELVARIA.md): offered for the night and co-op, never versus;
## its land is whole. Every lodge, the Trophy Hall and the far side of the falls can be walked to from the
## Landing, the lake's shore stands above its water, and the way over the gorge keeps to the fallen tree.
func _selvaria() -> void:
	check("selvaria" in SpawnRules.ARCHIPELAGO and Game.MAPS.has("selvaria") and not "selvaria" in Game.VERSUS_MAPS and "selvaria" in Game.ARCHIPELAGO_MAPS and "selvaria" in Board.MAPS,
		"Selvaria is offered for the night and co-op, never in versus, earns the Ascendant and has its boards")
	var place: Dictionary = Places.ALL.get("selvaria", {})
	check("selvaria" in Places.ORDER and Icons.exists(str(place.get("icon", ""))) and (place.get("tips", []) as Array).size() == 3 and str(place.get("lore", "")).length() > 60
		and PlacePicture.of("selvaria") != null and WorldAtlas.SEA_SPOTS.has("selvaria") and WorldAtlas.LINKS.has(["thalys", "selvaria", false]) and WorldAtlas.view_of("selvaria") == WorldAtlas.ARCHIPELAGO,
		"it has its place: its name, icon, lore and tips, its painted view, and its spot on the sea chart, sailed to from Thalys")
	check(Director.DAWN_SOUNDS.get("selvaria", "") == "dawn_selvaria" and Sfx.NAMES.has("dawn_selvaria") and Net.SOUNDS.find("dawn_selvaria") > Net.SOUNDS.find("spear_braced"), "its own dawn")
	check(CodexPanel.enemy_group("trophy_thrall") == 7 and CodexPanel.enemy_group("venadora") == 9 and CodexPanel.enemy_group("mutant_bee") == 6 and CodexPanel.enemy_group("cult_priest") == 8,
		"the Codex lists Selvaria's creatures under their own name")
	var was_map := Game.night_map
	var was_mode := Game.mode
	Game.night_map = "selvaria"
	Game.mode = Game.Mode.NIGHT
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var isle := World.new()
	space.add_child(isle)
	isle.setup(Game.Mode.NIGHT)
	check(Sfx.music_set == "selvaria" and (Sfx.MUSIC_SETS["selvaria"] as Array).all(func(n: String) -> bool: return n.begins_with("selva_") and ResourceLoader.exists("res://assets/music/%s.ogg" % n)), "Selvaria plays music of its own")
	if isle.director.running:
		var opening := isle.count_living()
		var want := isle.director.target_population()
		check(opening >= want and opening <= want + SelvaWildMind.BAND.y - 1, "the night opens with %d of the dead, not a band for each (%d wanted; bands come in up to %d)" % [opening, want, SelvaWildMind.BAND.y])
	check(ZombieDefs.ALL["bloodtick"].get("fixture", false) and ZombieDefs.ALL["springbough"].get("fixture", false), "ticks waiting on their trunks, like snares, take no room from the night's crowd")
	isle.director.set_process(false)
	for z: Zombie in isle.zombies.duplicate(): z.release()
	var t := isle.terrain
	check(isle.map_id == "selvaria" and not t.isle.is_empty(), "Selvaria is an island")
	var lodges := {}
	for s: Dictionary in isle.sanctuary_spots:
		lodges[int(s["lodge"])] = str(s["name"])
	check(lodges.size() == 5 and lodges.values().all(func(n: String) -> bool: return n != ""), "five hunting lodges, each named: %s" % ", ".join(lodges.values()))
	var named := isle.map_marks.map(func(mark: Dictionary) -> String: return str(mark["name"]))
	check(lodges.values().all(func(n: String) -> bool: return n in named), "every lodge is named on the map, so a horn's lodge can be found")
	check(isle.thickets.size() >= 40, "thickets to hide in all over the island (%d)" % isle.thickets.size())
	# The lake: its shore everywhere above its water, so no sheet of water hangs past the bank.
	var lake: MapSelva = null
	var stream: MapSelva = null
	var scene: Node = (load("res://maps/selvaria.tscn") as PackedScene).instantiate()
	for p: Node in scene.find_children("*", "Node3D", true, false):
		if p is MapSelva and (p as MapSelva).kind in ["lake", "stream"]:
			if (p as MapSelva).kind == "lake": lake = p
			else: stream = p
	var dry := true
	for k in 24:
		var at := Vector2(lake.position.x, lake.position.z) + Vector2.from_angle(TAU * k / 24.0) * (lake.size * 0.5 + 0.3)
		# Where the stream leaves the lake, the water runs on into its bed and its cut banks.
		var by_stream := false
		for i in stream.course.size() - 1:
			var s0 := Vector2(stream.course[i].x, stream.course[i].z)
			var s1 := Vector2(stream.course[i + 1].x, stream.course[i + 1].z)
			by_stream = by_stream or Geometry2D.get_closest_point_to_segment(at, s0, s1).distance_to(at) < stream.wide * 0.5 + 0.4 + MapSelva.STREAM_BANK
		dry = dry and (t.height(at.x, at.y) > lake.position.y + lake.wide or by_stream)
	check(dry, "the lake's shore stands above its water all the way round, but for the stream's outflow")
	# Its own rock out at sea, and the Hermit's cave in the crag (art pass, step 8e).
	var own_stacks := 0
	var old_stacks := 0
	var caves := 0
	for p: Node in scene.find_children("*", "Node3D", true, false):
		if p is MapSelva:
			own_stacks += int((p as MapSelva).kind == "sea_stack")
			caves += int((p as MapSelva).kind == "hermit_cave")
		elif p is MapFonta:
			old_stacks += int((p as MapFonta).kind == "sea_stack")
	# The Trophy Hall's walls stand higher over the ground either side than anyone jumps, even riding,
	# so nobody gets in over them, or is left inside with the gate shut.
	var lowest := INF
	var walls := 0
	var hall_floor := isle.ground_at(Vector3(-28, 0, -106))
	var rise := -INF # the ground outside the Hall over its floor, at its highest
	for p: Node in scene.find_children("*", "Node3D", true, false):
		if not (p is MapSelva and (p as MapSelva).kind == "hall_wall"):
			continue
		walls += 1
		var xf := (p as Node3D).transform
		var up := p.get_parent()
		while up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var piece := p as MapSelva
		for i in 9:
			var along := lerpf(-0.5, 0.5, i / 8.0) * piece.size
			if piece.opening.x > 0.0 and absf(along) < piece.opening.x * 0.5:
				continue
			for d: float in [0.6, 1.5, 3.0]:
				for side: float in [-1.0, 1.0]:
					var at := xf * Vector3(along, 0, side * d)
					lowest = minf(lowest, xf.origin.y + piece.wide - isle.ground_at(at))
				var out := xf * Vector3(along, 0, 4.0)
				if Vector2(out.x + 28.0, out.z + 106.0).length() < Vector2(xf.origin.x + 28.0, xf.origin.z + 106.0).length():
					out = xf * Vector3(along, 0, -4.0)
				rise = maxf(rise, isle.ground_at(out) - hall_floor)
	var leap := Player.JUMP_SPEED * 1.2
	check(walls >= 14 and lowest > leap * leap / (2.0 * Player.GRAVITY) + 0.3, "the Trophy Hall's walls stand at least %.1f m over the ground either side: more than a jump" % lowest)
	# And it stands up on its terrace, not down in a pit: no ground beside it outside is above its floor,
	# so nobody can fall in over a wall from higher ground (Mario, 14 Dec 2026).
	check(rise < 0.3, "the Trophy Hall stands on a terrace: the ground outside its walls is no higher than its floor (%.1f m)" % rise)
	check(SelvaHall.OPENING_TOP > SelvaHall.LINTEL_Y + 1.5, "and its gate fills the opening in the wall to the stone while it is shut")
	check(own_stacks == 4 and old_stacks == 0 and caves == 1, "Selvaria's sea stacks are of its own dark rock, and the Hermit has a cave against his crag")
	scene.free()
	var landing := Vector3(4, 0, 96)
	var goals: Array = []
	for s: Dictionary in isle.sanctuary_spots:
		goals.append([s["at"], s["name"]])
	goals.append([Vector3(-26, 0, -95), "the Trophy Hall's gate"]) # (shut: in through it, _trophy_hall)
	goals.append([Vector3(100, 0, -18), "the far side of the falls"])
	for g: Array in goals:
		var way := isle.grid.path(landing, g[0])
		check(way.size() > 1 and Vector2(way[-1].x - g[0].x, way[-1].z - g[0].z).length() < 4.0, "a way on foot from the Landing to %s" % g[1])
	# The gorge: one fallen tree across it, and a way over it that keeps to the tree.
	check(t.bridges().size() == 1, "one fallen tree spans the gorge")
	var deck: Dictionary = t.bridges()[0]
	var a: Vector2 = deck["a"]
	var along: Vector2 = deck["along"]
	var across: Vector2 = deck["across"]
	var mid: Vector2 = a + along * float(deck["length"]) * 0.5
	check(t.deck_y(deck, 0.5) > t.ground_height(mid.x, mid.y) + 5.0, "high over the stream (%.1f m)" % (t.deck_y(deck, 0.5) - t.ground_height(mid.x, mid.y)))
	var beside := mid + across * (float(deck["half"]) + 1.5)
	check(isle.grid.astar.is_point_solid(isle.grid.to_cell(Vector3(beside.x, 0, beside.y))) and not isle.grid.astar.is_point_solid(isle.grid.to_cell(Vector3(mid.x, 0, mid.y))),
		"the air beside the tree is shut to paths, the tree itself open")
	var over := isle.grid.path(Vector3(80, 0, 10), Vector3(100, 0, -18))
	var keeps := over.size() > 1
	for p: Vector3 in over:
		var q := Vector2(p.x, p.z) - a
		var run := q.dot(along)
		# Over the drop it keeps to the planks; on the level landings at its ends it may come at them aslant.
		if run > 0.0 and run < float(deck["length"]) and t.ground_height(p.x, p.z) < t.deck_y(deck, run / float(deck["length"])) - PathGrid.DECK_DROP:
			keeps = keeps and absf(q.dot(across)) < float(deck["half"])
	check(keeps, "the way over the falls keeps to the fallen tree")
	var you := isle.player
	you.set_physics_process(false)
	await frames(3)
	var south: Vector2 = deck["b"] - along * 1.5
	var north: Vector2 = a + along * 1.5
	await _walk_surface(you, Vector3(south.x, isle.ground_at(Vector3(south.x, 0, south.y)), south.y), Vector3(north.x, t.deck_y(deck, 0.1), north.y), "you can walk over the fallen tree")
	await _walk_surface(you, Vector3(-26, isle.ground_at(Vector3(-26, 0, -84)), -84), Vector3(-26, isle.ground_at(Vector3(-26, 0, -95.5)), -95.5), "you can walk down to the Trophy Hall's gate")
	await _selva_hunt(isle)
	space.queue_free()
	Game.night_map = was_map
	Game.mode = was_mode
	await frames(2)


## Selvaria's hunted night (SelvaHunt): the lodges on the clock, hiding in thickets, the sanctuary,
## and the quarry the hunt goes for first.
func _selva_hunt(isle: World) -> void:
	var hunt := isle.selva_hunt
	check(hunt != null and is_equal_approx(Game.night_length(), 720.0), "the hunt runs on Selvaria, and a night there lasts twelve minutes")
	var order: Array[int] = []
	for n in SelvaHunt.LODGE_ORDER.size():
		order.append(SelvaHunt.lodge_at(n * SelvaHunt.HORN_EVERY + 1.0))
	var unique := {}
	for n: int in order:
		unique[n] = true
	check(unique.size() == 5 and order.all(func(n: int) -> bool: return not hunt.lodge(n).is_empty()) and SelvaHunt.lodge_at(SelvaHunt.HORN_EVERY - 1.0) == order[0],
		"the horn moves the lit lodge on through all five, in turn")
	check(int(ceil(Game.night_length() / SelvaHunt.HORN_EVERY)) == SelvaHunt.LODGE_ORDER.size(), "one lodge for each stretch of the night between horns")
	var moves := true
	for n in order.size() - 1:
		moves = moves and Vector3(hunt.lodge(order[n])["at"]).distance_to(hunt.lodge(order[n + 1])["at"]) > 100.0
	check(moves, "each horn sends the party across the island")
	var you := isle.player
	you.dead = false
	isle.director.elapsed = 1.0
	hunt.set_physics_process(false) # each step by hand below
	hunt.quarry = 0
	# Hiding.
	var thicket: Vector3 = isle.thickets[0]
	var open_ground := Vector3(4, 0, 96)
	you.global_position = Vector3(open_ground.x, isle.ground_at(open_ground), open_ground.z)
	hunt._tick_player(you, 0.1)
	var seen_open := you.sight_factor()
	you.global_position = Vector3(thicket.x, isle.ground_at(Vector3(thicket.x, 0, thicket.y)), thicket.y)
	hunt._tick_player(you, 0.1)
	check(you.hidden_left > 0.0 and is_equal_approx(you.sight_factor(), seen_open * SelvaHunt.THICKET_SIGHT * (1.0 - SelvaHunt.DARK_HIDE * SelvaFlora.dark_at(thicket.x, thicket.y))) and
		not you.status_effects().any(func(e: Dictionary) -> bool: return e["icon"] == "tree+eye_closed"), "in a thicket enemies see you only from close by")
	var chip := Hud.hiding_chip(you)
	check(chip.size() == 3 and str(chip[0]) == "Hidden in the bushes" and Icons.exists(str(chip[1])), "and the row under the clock says plainly that the bushes hide you (not a status icon)")
	var watcher_at := you.global_position + Vector3(9.0, 0, 0)
	isle.spawn_zombie("selva_beater", watcher_at)
	var watcher: Zombie = isle.zombies.back()
	watcher.position = watcher_at
	watcher.look_at(you.global_position, Vector3.UP, true)
	var near := watcher._sight * SelvaHunt.THICKET_SIGHT
	check(not watcher._can_see(you, you.global_position - watcher.position, near + 1.0) and watcher._sight > near + 1.0, "an enemy a little further off than that does not see you there")
	watcher.release()
	you.attack_count += 1
	hunt._tick_player(you, 0.1)
	check(you.hidden_left <= 0.0 and is_equal_approx(you.cover_broken_left, SelvaHunt.COVER_BREAK), "attacking gives you away for a moment")
	check(not Hud.hiding_chip(you).is_empty() and str(Hud.hiding_chip(you)[0]) == "In the bushes, but seen", "and the row under the clock says so")
	hunt._tick_player(you, SelvaHunt.COVER_BREAK + 0.1)
	hunt._tick_player(you, 0.1)
	check(you.hidden_left > 0.0, "and then you are hidden again")
	var out_at := you.global_position
	you.global_position = Vector3(open_ground.x, isle.ground_at(open_ground), open_ground.z)
	hunt._tick_player(you, 0.1)
	check(Hud.hiding_chip(you).is_empty(), "out of the bushes, nothing about them")
	you.global_position = out_at
	hunt._tick_player(you, 0.1)
	you.burn_time = 2.0
	hunt._tick_player(you, 0.1)
	check(you.hidden_left <= 0.0, "burning, you are your own torch: no thicket hides you")
	you.burn_time = 0.0
	# The sanctuary.
	var lit := hunt.lit_lodge()
	you.global_position = Vector3(lit["at"].x, isle.ground_at(lit["at"]), lit["at"].z)
	you.hp = you.max_hp() * 0.5
	var before := you.hp
	hunt.kindle = 0.0
	hunt._tick_player(you, 1.0)
	check(you.sanctuary_left <= 0.0 and you.hp == before, "until its fire has caught, the lit lodge does not mend you")
	var cached := isle.pickups.size()
	hunt._kindle_tick(SelvaHunt.KINDLE * 0.5)
	check(not hunt.kindled() and is_equal_approx(hunt.kindle, 0.5), "standing at its hearth, you kindle it")
	hunt._kindle_tick(SelvaHunt.KINDLE * 0.5 + 0.1)
	check(hunt.kindled() and isle.pickups.size() == cached + 2, "it catches, and leaves a cache of food and arrows")
	hunt._tick_player(you, 1.0)
	check(you.sanctuary_left > 0.0 and is_equal_approx(you.hp - before, SelvaHunt.LODGE_MEND), "the lit lodge mends you, %s health a second" % SelvaHunt.LODGE_MEND)
	var rose_near := false
	for k in 40:
		var at := isle._pick_spawn_point()
		rose_near = rose_near or (at != Vector3.INF and Vector2(at.x - lit["at"].x, at.z - lit["at"].z).length() < SelvaHunt.LODGE_CALM)
	check(not rose_near, "nothing rises near the lit lodge")
	var dark := hunt.lodge(order[1])
	you.global_position = Vector3(dark["at"].x, isle.ground_at(dark["at"]), dark["at"].z)
	hunt._tick_player(you, 1.0)
	check(you.sanctuary_left <= 0.0, "a dark lodge is no sanctuary")
	# The quarry.
	hunt._pick_quarry()
	check(hunt.quarry == isle.peer_of(you), "alone, you are always the quarry")
	hunt._tick_player(you, 0.1)
	you.global_position = Vector3(open_ground.x, isle.ground_at(open_ground), open_ground.z)
	hunt._tick_player(you, 0.1)
	check(is_equal_approx(you.sight_factor(), seen_open * SelvaHunt.QUARRY_SIGHT) and you.status_effects().any(func(e: Dictionary) -> bool: return e["icon"] == "antlers+target"),
		"the quarry is seen from further away, and the status bar says so")
	var info := {"name": "Wren", "class": "infantry", "team": 0}
	var other := Avatar.new(isle, Net.BOT_BASE + 91, info)
	isle.add_child(other)
	isle.players.append(other)
	other.global_position = you.global_position + Vector3(3, 0, 0)
	var from := you.global_position + Vector3(10, 0, 0)
	check(isle.nearest_player(from) == you, "enemies go for the quarry before a nearer player (%.0f m against %.0f m)" % [from.distance_to(you.global_position), from.distance_to(other.global_position)])
	hunt.quarry = isle.peer_of(other)
	check(isle.nearest_player(from) == other, "and for the nearer player once someone else is the quarry")
	hunt._pick_quarry()
	check(hunt.quarry == isle.peer_of(you), "the next horn picks someone other than the last quarry")
	isle.players.erase(other)
	other.queue_free()
	hunt.quarry = 0
	hunt.set_physics_process(true)
	await frames(2)
	await _selva_beaters(isle)
	await _selva_springbough(isle)
	await _selva_glowcap(isle)
	await _selva_hunted(isle)
	await _selva_master(isle)
	await _venadora(isle)
	await _trophy_thralls(isle)
	await _bristle_sow(isle)
	await _bloodtick(isle)
	await _white_hart(isle)
	await _hounds_and_owls(isle)
	await _selva_archer(isle)
	await _selva_rebuild(isle)
	await _trophy_hall(isle)
	await _selva_weapons(isle)
	await _selva_bots(isle)
	await _selva_fixes(isle)


## The game in Valencian (DEC-043): found whole, with what fills its holes, and shown without touching the text itself.
func _lingo() -> void:
	check(Game.language == "en" and not Lingo.on and Lingo.say("Settings") == "Settings", "the checks read English")
	Lingo.speak("ca")
	for pair: Array in [["Survive the Night", "Sobreviu a la Nit"], ["Level 3! Choose an ability", "Nivell 3! Tria una habilitat"], ["3.5 m", "3,5 m"], ["Version 0.24.0", "Versió 0.24.0"],
			["[danger]The Sky Quay is lost[/danger]\nResolve 40", "[danger]Hem perdut el Moll del Cel[/danger]\nDeterminació: 40"], ["The east gate has fallen!", "Ha caigut la porta de l'est!"],
			["EAST", "EST"], ["14 April 2026", "14 d'abril de 2026"], ["Bought: Snake. In the Store", "Comprat: Serp. A la Botiga"], ["Woodrunner", "Woodrunner"], ["12:30", "12:30"]]:
		var said := Lingo.say(pair[0])
		check(said == pair[1] and Lingo.say(said) == said, "\"%s\" is \"%s\"" % [str(pair[0]).replace("\n", " / "), said.replace("\n", " / ")])
	# What is written with its numbers when it is shown is found too: every upgrade, and every ability of every class.
	var lost: Array[String] = []
	for id: String in Magitech.CARDS.keys() + Magitech.FRAMES.keys() + Magitech.CORES.keys() + Magitech.STYLES.keys() + Magitech.SYNERGIES.keys() + Magitech.FORMS.keys() + Magitech.FEATS.keys():
		var says := Magitech.says(id)
		var said := Lingo.say(says)
		if said == says or said.contains("{") or RegEx.create_from_string("\\d+").search_all(says).size() != RegEx.create_from_string("\\d+").search_all(said).size():
			lost.append(id)
	for id: String in ClassDefs.ALL:
		if id == Magitech.ID: continue
		var t := AbilityData.tree(id)
		var all: Array = []
		for step: Variant in t["core"]: all.append_array(step)
		for spec: Dictionary in t["specs"]:
			all.append(spec["entry"])
			for step: Variant in spec["path"]: all.append_array(step)
			all.append(spec["final"])
		for a: Dictionary in all:
			for line: String in [a["name"], a["desc"]]:
				if line != "" and Lingo.say(line) == line and not line in ["Berserker", "Napalm", "Eureka!", "Conductor", "Mutagen", "Meteor", "Miasma", "Inventor"]: lost.append("%s: %s" % [id, line])
	for id: String in ZombieDefs.ALL:
		for key: String in ["desc", "lore", "first_words", "last_words"]:
			var line := str(ZombieDefs.ALL[id].get(key, ""))
			if line != "" and Lingo.say(line) == line: lost.append("%s %s" % [id, key])
	check(lost.is_empty(), "every description is told in Valencian (%d lost: %s)" % [lost.size(), ", ".join(lost.slice(0, 6))])
	var label := Label.new()
	label.text = "Level 7"
	add_child(label)
	check(label.text == "Level 7" and label.atr(label.text) == "Nivell 7", "a label shows it, and keeps its own words")
	label.queue_free()
	var effects := {}
	for span: Dictionary in EffectText.spans(Lingo.say("Poisoned, heal 5, take 30% less damage")) + EffectText.spans("Els colps enverinen, cures 5, i reps un 30% menys de dany"):
		effects[span["effect"]] = true
	check(effects.has("poison") and effects.has("heal") and effects.has("defence"), "effects keep their colours (%s)" % ", ".join(effects.keys()))
	var t0 := Time.get_ticks_usec()
	for i in 500: Lingo.say("%d kills" % (900 + i))
	var each := (Time.get_ticks_usec() - t0) / 500.0
	check(each < 400.0, "a line never seen before takes %.0f millionths of a second" % each)
	Lingo.speak("en")
	check(Lingo.say("Settings") == "Settings" and label.atr("Settings") == "Settings", "and back to English")



## Selvaria's planting is kept between worlds, as Fontanova's is (step 9b): a second world places the
## first's floor and faces again, and thickets left for a kept planting that turns out not to fit (the
## land changed) are planted after all. Its trees have a far version, drawn past SelvaFlora.TREE_NEAR.

## Campanara (DEC-030, docs/CAMPANARA.md): offered, its place, its night of ten minutes with no god, its
## towers, the Arrival on the merchant ship, ringing and silencing, the Armada, the gunships and Vespers.
## Astravale and its Conquest (docs/ASTRAVALE.md).
func _astravale() -> void:
	check(Game.CONQUEST_MAPS.has("astravale") and not Game.MAPS.has("astravale"), "Astravale is a land to conquer, not one of the night's maps")
	var place: Dictionary = Places.ALL.get("astravale", {})
	check("astravale" in Places.ORDER and Icons.exists(str(place.get("icon", ""))) and (place.get("tips", []) as Array).size() >= 3 and str(place.get("lore", "")).length() > 80,
		"Astravale has its place: icon, lore and tips")
	check(PlacePicture.of("astravale") != null and WorldAtlas.view_of("astravale") == WorldAtlas.CONQUESTS and not WorldAtlas.SEA_SPOTS.has("astravale") and not WorldAtlas.LINKS.any(func(l: Array) -> bool: return "astravale" in l), "its painted view, and a chart of the Navy's own, apart from the Archipelago's")
	check(AstraMind.KINDS.all(func(id: String) -> bool: return ZombieDefs.ALL.has(id) and Icons.exists(str(ZombieDefs.ALL[id]["icon"]).split("+")[0]) and CodexPanel.enemy_group(id) in [9, 11] and Sfx.NAMES.has(Zombie.MESENLLA_VOICES[id]) and Sfx.NAMES.has(Zombie.MESENLLA_HURT[id]) and Sfx.NAMES.has(Zombie.MESENLLA_DEATHS[id])),
		"each of its keepers has its words, icon, place in the Codex and voices")
	var was_mode := Game.mode
	var was := Game.conquest
	Game.conquest = true
	Game.mode = Game.Mode.NIGHT
	check(Game.current_map() == "astravale", "Conquest is played on Astravale")
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var land := World.new()
	space.add_child(land)
	land.setup(Game.Mode.NIGHT)
	var war := land.astra_war
	var you := land.player
	you.guard_left = 99999.0
	check(war != null and land.light_bridges.size() == 12 and Sfx.music_set == "astravale" and (Sfx.MUSIC_SETS["astravale"] as Array).all(func(n: String) -> bool: return ResourceLoader.exists("res://assets/music/%s.ogg" % n)),
		"seven regions, twelve bridges, and music of its own")
	# Every ward-stone, standard and landing is somewhere one can stand, and each region can be walked end to end.
	var bad: Array[String] = []
	for i in AstraLand.COUNT:
		var stand := war.standard_at(i)
		if absf(land.ground_at(stand + Vector3.UP * 0.5) - stand.y) > 0.4:
			bad.append("%s's standard" % AstraLand.SHORT[i])
		if i == AstraLand.ORRERY:
			continue
		var from := AstraLand.spot(i, AstraLand.LANDINGS[i].x, AstraLand.LANDINGS[i].y)
		var way := land.grid.route(from, stand)
		if way.is_empty() or way[way.size() - 1].distance_to(Vector3(stand.x, way[way.size() - 1].y, stand.z)) > 3.0:
			bad.append("the way to %s's standard" % AstraLand.SHORT[i])
	var walls: Array[String] = []
	for b in land.light_bridges:
		for far in 2:
			var end: Vector2 = b.deck["b"] if far else b.deck["a"]
			var on := (b.deck["along"] as Vector2) * (1.0 if far else -1.0)
			for k in 6:
				var q := end + on * 0.5 * k
				if land.terrain.ground_height(q.x, q.y) > land.terrain.deck_y(b.deck, float(far)) + 0.45:
					walls.append("%s-%s" % [AstraLand.SHORT[b.ends.x], AstraLand.SHORT[b.ends.y]])
					break
	# And walked onto, from the land, at both ends of each.
	var was_phase := war.phase
	war.phase = AstraWar.Phase.WAR
	war.set_physics_process(false)
	land.director.set_physics_process(false)
	you.aboard = -1
	for b in land.light_bridges:
		b.set_lit(true, true)
	await frames(2)
	for b in land.light_bridges:
		for far in 2:
			var end: Vector2 = b.deck["b"] if far else b.deck["a"]
			var out := (b.deck["along"] as Vector2) * (-1.0 if far else 1.0)
			# Straight at it, and from either side, where the end of its curb used to hold whoever came (LL-099).
			for aside: float in [0.0, 3.4, -3.4]:
				var from := end - out * (6.0 if aside == 0.0 else 3.0) + out.orthogonal() * aside
				you.canopy = false
				you.velocity = Vector3.ZERO
				you.global_position = Vector3(from.x, land.terrain.ground_height(from.x, from.y) + 0.1, from.y)
				you.yaw = atan2(-out.x, -out.y)
				you.rotation.y = you.yaw
				you.input_move = Vector2(0, -1)
				var gone := 0.0
				for k in 140:
					await frames(1)
					gone = (Vector2(you.global_position.x, you.global_position.z) - end).dot(out)
					if gone > 3.0:
						break
				if gone <= 3.0:
					walls.append("onto %s-%s at end %d, from %.0f aside" % [AstraLand.SHORT[b.ends.x], AstraLand.SHORT[b.ends.y], far, aside])
	you.input_move = Vector2.ZERO
	for b in land.light_bridges:
		b.set_lit(false, true)
	war.phase = was_phase
	war.set_physics_process(true)
	land.director.set_physics_process(true)
	check(walls.is_empty(), "no bridge ends against a bank of earth (%s)" % ", ".join(walls))
	check(bad.is_empty(), "every region can be walked from its landing to its standard (%s)" % ", ".join(bad))
	land.director.elapsed = 0.5
	war.chosen = -1
	await frames(4)
	# The flight.
	check(war.phase == AstraWar.Phase.FLIGHT and you.aboard == war.flagship.index and you.global_position.y > 50.0, "the match starts on the flagship's deck, high over the cloud (%s)" % you.global_position)
	check(not war.may_leap(you), "nobody leaps before the landing is chosen")
	you.deck = AstraWar.DECK_GUNS[0]
	await frames(2)
	check(war.gun_by(you) == 0 and war.fire_gun(you), "a deck gun fires for whoever stands at it")
	war.vote(AstraLand.FOUNDRY)
	land.director.elapsed = AstraWar.CHOOSE_SOON + 0.2
	await frames(3)
	check(war.chosen == AstraLand.FOUNDRY, "the landing chosen is the one asked for")
	land.director.elapsed = war.chosen_at + AstraWar.TURN_IN + 0.3
	await frames(90)
	var under := AstraLand.region_at(you.global_position, 10.0)
	check(AstraWar.CHOOSE_SOON + AstraWar.TURN_IN + AstraWar.LEAP_WAIT < 15.0 and AstraWar.CHOOSE_BY + AstraWar.TURN_IN + AstraWar.LEAP_WAIT < 27.0, "nobody waits long to land: within 15 s of choosing at once, 27 s at the most")
	check(war.may_leap(you) and under == AstraLand.FOUNDRY, "the ship stands over it, and you may leap (over %d)" % under)
	war.leave(you, true)
	await frames(3)
	check(you.canopy and war.phase == AstraWar.Phase.WAR, "a canopy opens, and the war begins")
	for z: Zombie in land.zombies.duplicate():
		if z.type_id in ["glasswing", "skyray"]:
			z.release()
	# The two weapons of the land.
	var held: Array = you.slots.duplicate()
	for id: String in ["warden_glaive", "lumen_hoop"]:
		check(WeaponDefs.ALL[id]["maps"] == ["astravale"] and WeaponDefs.mesh(id) != null and WeaponDefs.mesh(id).get_surface_count() == 2 and Icons.exists(Icons.weapon(id)) and Icons.weapon(id) == id,
			"%s is found on Astravale, with its model and icon" % WeaponDefs.ALL[id]["name"])
	you.canopy = false
	you.global_position = war.standard_at(AstraLand.FOUNDRY) + Vector3(0, 0.1, 1.0)
	you.slots = ["warden_glaive", "lumen_hoop"]
	you.current = 0
	you._equip()
	var cut := [0]
	for k in 3:
		you._cleave_idle = 0.0
		you._do_melee_hit()
		cut[0] = land.find_children("*", "Projectile", true, false).filter(func(s: Projectile) -> bool: return s.visible and s.pierce == 99).size()
		check(cut[0] == (1 if k == 2 else 0), "the glaive's blow %d lets %s crescent go" % [k + 1, "a" if k == 2 else "no"])
	you.own_ammo.clear()
	you.give_weapon("lumen_hoop")
	check(you.own_ammo.get("lumen_hoop", 0) == 16, "the hoop holds 16 shots")
	you.slots = held
	you.current = 0
	you._equip()
	# A region: its garrison and its wards, then the standard.
	you.canopy = false
	you.global_position = war.standard_at(AstraLand.FOUNDRY) + Vector3(0, 0.1, 1.0)
	you.velocity = Vector3.ZERO
	await frames(30)
	var stones := land.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and z.type_id == "ward_stone")
	check(stones.size() >= 3 and war.wards_left(AstraLand.FOUNDRY) == 3 and war.living_in(AstraLand.FOUNDRY) > 3, "three ward-stones and a garrison hold it")
	var before: float = war.hold[AstraLand.FOUNDRY]
	await frames(20)
	check(war.hold[AstraLand.FOUNDRY] <= before, "its standard cannot be raised while a ward-stone stands")
	for z: Zombie in stones:
		if AstraLand.region_at(z.position, 4.0) == AstraLand.FOUNDRY:
			z.take_damage(99999.0, Vector3.FORWARD, 0.0, z.centre())
	await frames(4)
	check(war.wards_left(AstraLand.FOUNDRY) == 0, "broken, they are gone")
	for z: Zombie in land.zombies.duplicate():
		z.release()
	var rate: float = war.hold[AstraLand.FOUNDRY]
	for k in 60:
		you.global_position = war.standard_at(AstraLand.FOUNDRY) + Vector3(0, 0.1, 1.0)
		await frames(1)
	check(war.hold[AstraLand.FOUNDRY] > rate, "standing by it raises it (%.3f)" % (war.hold[AstraLand.FOUNDRY] - rate))
	var plain := you.m("melee_damage")
	war.take(AstraLand.FOUNDRY)
	await frames(3)
	check(is_equal_approx(you.m("melee_damage") - plain, AstraWar.FOUNDRY_MORE), "the Foundry taken, you hit %d%% harder (%.2f, from %.2f)" % [int(AstraWar.FOUNDRY_MORE * 100.0), you.m("melee_damage"), plain])
	var lit := land.light_bridges.filter(func(b: LightBridge) -> bool: return b.lit)
	check(lit.size() == 2 and lit.all(func(b: LightBridge) -> bool: return AstraLand.FOUNDRY in [b.ends.x, b.ends.y] and not AstraLand.ORRERY in [b.ends.x, b.ends.y]), "taken, its two bridges round the ring are lit (%d)" % lit.size())
	await frames(int(LightBridge.SPREAD * Engine.physics_ticks_per_second) + 10)
	var over := (lit[0] as LightBridge).deck
	var middle: Vector2 = (over["a"] as Vector2).lerp(over["b"], 0.5)
	check(land.ground_at(Vector3(middle.x, 60.0, middle.y)) > 0.0, "a lit bridge can be stood on (%.1f)" % land.ground_at(Vector3(middle.x, 60.0, middle.y)))
	var next := war.standard_at(AstraLand.QUAY)
	var path := land.grid.route(war.standard_at(AstraLand.FOUNDRY), war.waypoint(war.standard_at(AstraLand.FOUNDRY), next))
	check(path.size() > 2, "and guardians find their way over it (%d steps)" % path.size())
	# The Armada comes; a strike; a region lost; the end of its resolve.
	war._muster = 0.0
	await frames(20)
	check(land.allies.any(func(a: Ally) -> bool: return a.kind in Ally.ARMADA), "the Armada's soldiers come down beside you")
	war.take(AstraLand.QUAY)
	check(war.home_region(Vector3.ZERO) == AstraLand.QUAY, "with the Sky Quay, that is where you come back")
	var raw := war.might()
	check(is_equal_approx(raw.x, (1.0 + AstraWar.MIGHT_HP * war.owned_count()) * AstraWar.ALONE_HP) and is_equal_approx(raw.y, (1.0 + AstraWar.MIGHT_DAMAGE * war.owned_count()) * AstraWar.ALONE_DAMAGE), "each region taken wakes the rest further, and alone they are softer (%.2f, %.2f)" % [raw.x, raw.y])
	# Alone, what is taken stays taken.
	war.owned[AstraLand.COURT] = true
	war._next_strike = 0.0
	await frames(4)
	check(not war.struck_back() and war.strike < 0 and war.gift(AstraLand.LAKE) != AstraWar.GIFTS[AstraLand.LAKE], "alone, nobody comes to take a region back")
	land.players.append(you) # (as if there were two)
	await frames(4)
	check(war.struck_back() and war.strike >= 0 and war.gift(AstraLand.LAKE) == AstraWar.GIFTS[AstraLand.LAKE], "in company, they do")
	land.players.pop_back()
	war.strike = -1
	war.owned[AstraLand.COURT] = false
	check(war.strike_warning() == AstraWar.STRIKE_WARN, "a strike is seen %d s before" % int(AstraWar.STRIKE_WARN))
	war.owned[AstraLand.LAKE] = true
	check(war.strike_warning() == AstraWar.STRIKE_WARN + AstraWar.LAKE_WARN, "and %d s sooner with the Mirror Lake" % int(AstraWar.LAKE_WARN))
	war.owned[AstraLand.LAKE] = false
	# One of a strike that is lost somewhere does not keep it going for ever.
	war.strike = AstraLand.QUAY
	war.strike_on = true
	war.strike_lands = war.elapsed() - AstraWar.STRIKE_STRAY - 1.0
	land.spawn_zombie("warden", war.standard_at(AstraLand.FOUNDRY) + Vector3(3, 0, 0))
	var astray: Zombie = land.zombies.back()
	astray.astra_march = AstraLand.QUAY
	await frames(6)
	check(not astray.is_alive() and war.strike < 0 and war.owned[AstraLand.QUAY], "a strike ends when all that is left of it has lost its way")
	war.resolve = 60.0
	war.lose(AstraLand.QUAY)
	check(is_equal_approx(war.resolve, 60.0 - AstraWar.LOST_COST) and war.wards_left(AstraLand.QUAY) == AstraWar.RETAKE_WARDS, "a region lost costs %d resolve, and %d ward-stone stands there again" % [int(AstraWar.LOST_COST), AstraWar.RETAKE_WARDS])
	# A fall, and a death: both bring you back.
	you.global_position = Vector3(-60, -8, 118)
	await frames(4)
	check(you.canopy and AstraLand.region_at(you.global_position, 0.0) >= 0, "falling off the land, a canopy sets you over it again")
	you.canopy = false
	var had := war.resolve
	you.guard_left = 0.0
	you._kill()
	await frames(2)
	check(you.dead and is_equal_approx(war.resolve, had - AstraWar.DEATH_COST[0]) and war.respawn_left > 0.0, "a death costs %d resolve, and you are on your way back" % int(AstraWar.DEATH_COST[0]))
	war.respawn_left = 0.02
	await frames(6)
	check(not you.dead and you.hp > 0.0, "and are back")
	you.guard_left = 99999.0
	# The Orrery.
	for i: int in [AstraLand.QUAY, AstraLand.ORCHARD, AstraLand.COURT]:
		war.take(i)
	check(war.open(), "four regions open the Orrery")
	await frames(50)
	check(land.astra_statues.any(func(s: Dictionary) -> bool: return not s["stands"]), "some of the Court's statues have stepped down from their plinths")
	check(land.allies.any(func(a: Ally) -> bool: return a.kind == Ally.WOKEN), "guardians of the Sleeping Court have woken for you")
	# Few beside you (Mario: "less allies at Astravale"): two of the Navy and two of the Court, however many regions.
	var with_you := land.allies.filter(func(a: Ally) -> bool: return not a.dead and a.kind in Ally.ARMADA and not a.has_meta("guards")).size()
	var of_court := land.allies.filter(func(a: Ally) -> bool: return not a.dead and a.kind == Ally.WOKEN).size()
	check(AstraWar.SQUAD == 2 and AstraWar.COURT_WAKES == 2 and AstraWar.GUARDS == 1 and with_you <= 2 and of_court <= 2, "few allies fight beside you (%d of the Navy, %d of the Court)" % [with_you, of_court])
	you.canopy = false
	you.global_position = war.standard_at(AstraLand.ORRERY) + Vector3(0, 0.2, 14.0)
	you.velocity = Vector3.ZERO
	for k in 300:
		await frames(1)
		if war.boss:
			break
	check(war.boss != null and war.boss.type_id == "astrarch", "the Astrarch comes to whoever walks in")
	if war.boss:
		war.call_planets(war.standard_at(AstraLand.ORRERY), AstraMind.PLANET_FAR)
		await frames(3)
		check(war.boss.is_boss(), "and is a boss")
		war.boss.take_damage(999999.0, Vector3.FORWARD, 0.0, war.boss.centre())
	for k in 900:
		await frames(1)
		if war.phase == AstraWar.Phase.WON:
			break
	check(war.phase == AstraWar.Phase.WON and land.director._won, "with it broken, Astravale is taken")
	space.queue_free()
	await frames(3)
	# And the other end: resolve gone.
	var hall := SubViewport.new()
	hall.own_world_3d = true
	add_child(hall)
	var other := World.new()
	hall.add_child(other)
	other.setup(Game.Mode.NIGHT)
	other.player.guard_left = 99999.0
	var home := [false]
	other.astra_lost.connect(func() -> void: home[0] = true)
	other.astra_war.phase = AstraWar.Phase.WAR
	other.astra_war.take(AstraLand.QUAY)
	other.astra_war.resolve = 5.0
	other.astra_war.lose(AstraLand.QUAY)
	for k in 600:
		await frames(1)
		if home[0]:
			break
	check(other.astra_war.phase == AstraWar.Phase.LOST and home[0] and not other.director._won, "with no resolve left, the Armada withdraws and the match is lost")
	hall.queue_free()
	await frames(3)
	Game.conquest = was
	Game.mode = was_mode


func _campanara() -> void:
	check("campanara" in SpawnRules.ARCHIPELAGO and Game.MAPS.has("campanara") and "campanara" in Game.ARCHIPELAGO_MAPS and not "campanara" in Game.VERSUS_MAPS,
		"Campanara is an island of the Archipelago, for the night and co-op, never versus")
	var place: Dictionary = Places.ALL.get("campanara", {})
	check("campanara" in Places.ORDER and Icons.exists(str(place.get("icon", ""))) and (place.get("tips", []) as Array).size() >= 3 and str(place.get("lore", "")).length() > 80,
		"Campanara has its place: icon, lore and tips")
	check(PlacePicture.of("campanara") != null and WorldAtlas.SEA_SPOTS.has("campanara") and WorldAtlas.LINKS.has(["selvaria", "campanara", false]) and not (load("res://scripts/world_atlas.gd") as Script).get_script_constant_map().has("UNCHARTED"),
		"its painted view and its spot on the sea chart, sailed to from Selvaria, and no uncharted island left")
	check(Director.DAWN_SOUNDS.get("campanara", "") == "dawn_campanara" and Sfx.NAMES.has("dawn_campanara") and Net.SOUNDS.has("dawn_campanara"), "the dawn sensed on Campanara has its own bells")
	check(CodexPanel.enemy_group("bell_silencer") == 10 and Icons.exists("bell_silencer"), "the Bell-Silencer is in the Codex with the war for Campanara, with its icon")
	var was_map := Game.night_map
	var was_mode := Game.mode
	Game.night_map = "campanara"
	Game.mode = Game.Mode.NIGHT
	check(Game.night_length() == 720.0, "the night on Campanara is twelve minutes")
	var space := SubViewport.new()
	space.own_world_3d = true
	add_child(space)
	var isle := World.new()
	space.add_child(isle)
	isle.setup(Game.Mode.NIGHT)
	var war := isle.campana_war
	isle.player.guard_left = 99999.0 # (the parts below are tried without the player being hurt)
	check(Sfx.music_set == "campanara" and (Sfx.MUSIC_SETS["campanara"] as Array).all(func(n: String) -> bool: return n.begins_with("campana_") and ResourceLoader.exists("res://assets/music/%s.ogg" % n)),
		"Campanara plays music of its own: battle and bells")
	check(war != null and not isle.director.requires_regent(), "the battle for the bells runs, and dawn waits for no god")
	if war == null:
		space.queue_free()
		Game.night_map = was_map
		Game.mode = was_mode
		return
	var names := {}
	for t: Dictionary in isle.campana_towers:
		names[int(t["index"])] = str(t["title"])
	check(names.size() == CampanaWar.TOWERS and range(CampanaWar.TOWERS).all(func(i: int) -> bool: return names.get(i, "") == CampanaWar.TOWER_NAMES[i]), "five bell towers, each named: %s" % ", ".join(names.values()))
	check(not isle.carillon.is_empty() and (isle.carillon["faces"] as Array).size() == 4 and (isle.carillon["jacks"] as Array).size() == 2, "the Carillon: four clock faces and two jacquemarts")
	check(war.ships.size() == 4 + CampanaWar.FERRIES.size() and war.vespers != null and war.merchant != null and war.lauds != null and isle.campana_chimneys.size() >= 3, "the gunships, Vespers, Lauds and the merchant ship are there, and the Foundry's chimneys")
	await _campanara_mountain(isle, war)
	# The Arrival: aboard the merchant ship, out at sea; no tribe rises until it grounds.
	isle.director.elapsed = 1.0
	await frames(4)
	check(isle.player.aboard == war.merchant.index and isle.player.global_position.x < -180.0 and isle.terrain.isle_past(isle.player.global_position.x, isle.player.global_position.z) > 40.0,
		"the night starts on the merchant ship's deck, out at sea (%s)" % isle.player.global_position)
	check(war.spawn_point("drowned_sailor") == Vector3.INF, "no tribe rises before the ship runs aground")
	isle.director.elapsed = CampanaWar.ARRIVAL_ASHORE + 0.5
	await frames(4)
	var spot: Vector3 = isle.start_spots[0] if not isle.start_spots.is_empty() else Vector3.INF
	check(isle.player.aboard < 0 and Vector2(isle.player.global_position.x - spot.x, isle.player.global_position.z - spot.z).length() < 1.5,
		"anyone still aboard after it grounds is set down on the cove's beach, where they can walk (at %s)" % isle.player.global_position)
	isle.director.set_process(false)
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	# (The Armada and the gunships stand down while each part is tried alone.)
	war._muster = INF
	war._next_broadside[0] = INF
	war._next_broadside[1] = INF
	for a: Ally in isle.allies.duplicate():
		a.deactivate()
		isle.allies.erase(a)
	# Ringing a silent tower: stand at its rope with no enemy near.
	var ridge := war.tower(2)
	check(not war.ringing[2], "the Bell of Venadora is the tribes' at first, silent")
	isle.player.global_position = ridge["rope_at"] + Vector3(0, 0.05, 0)
	isle.player.velocity = Vector3.ZERO
	var steps := int(ceil((CampanaWar.RING_TIME + 0.5) * Engine.physics_ticks_per_second))
	for i in steps:
		await get_tree().physics_frame
		isle.player.global_position = ridge["rope_at"] + Vector3(0, 0.05, 0)
		if war.ringing[2]:
			break
	check(war.ringing[2], "standing at its rope rings it again (%.2f of the way)" % war.progress[2])
	# A peal staggers the tribes round its foot.
	isle.spawn_zombie("drowned_sailor", ridge["at"] + Vector3(3, 0, 3))
	var near: Zombie = isle.zombies.back()
	war._peal(2)
	check(near._stun > 0.0, "a peal staggers the tribes at its tower's foot")
	near.release()
	# A Bell-Silencer climbs a ringing tower and muffles it; while it lives up there it cannot be rung.
	var foundry := war.tower(0)
	isle.spawn_zombie("bell_silencer", foundry["ladder_foot"] + Vector3(4, 0, 0))
	var silencer: Zombie = isle.zombies.back()
	var watch: Vector3 = foundry["rope_at"] + (foundry["facing"] as Vector3) * 8.0
	isle.player.global_position = Vector3(watch.x, isle.ground_at(watch) + 0.05, watch.z)
	var climbed := false
	for i in int(90.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if CampanaMind.climbing(silencer) == 0:
			climbed = true
		if not war.ringing[0]:
			break
	check(climbed and not war.ringing[0], "a Bell-Silencer climbs the Founders' Bell's ladder and muffles its bell (%s, alive %s, hp %.0f, player dead %s, at %s)" % [(silencer.mesenlla_mind as CampanaMind).phase, silencer.is_alive(), silencer.hp, isle.player.dead, silencer.position])
	check(CampanaMind.muffled_by_living(isle, 0), "while it lives up there, the tower cannot be rung")
	var high := silencer.position.y
	silencer.take_damage(9999.0, Vector3.FORWARD, 0.0, silencer.centre())
	await frames(int(1.5 * Engine.physics_ticks_per_second))
	check(not CampanaMind.muffled_by_living(isle, 0) and silencer.position.y < high - 3.0, "shot down, it falls from the tower and the bell can be rung again")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	# The Brass Armada musters near the players, behind the front.
	isle.player.global_position = Vector3(-80, isle.ground_at(Vector3(-80, 0, 16)), 16)
	war._muster = 0.0
	war._tick_muster(0.1)
	war._muster = 0.0
	war._tick_muster(0.1)
	check(war.armada_alive() >= 1 and isle.allies.any(func(a: Ally) -> bool: return a.kind in Ally.ARMADA and not a.dead), "a soldier of the Brass Armada musters near the players")
	# A gunship's broadside: marked, then landing on the tribes, and nobody's kill.
	# On land near the player (a ship's orbit can be over the sea), and the
	# target is pinned so it cannot walk out of the shells' blast while they fall.
	var below := Vector3.INF
	for tries in 6:
		below = isle.spawn_point_near(Vector3(-80, 0, 2), 0.0, 8.0)
		if below != Vector3.INF:
			break
	check(below != Vector3.INF, "there is ground for the broadside test")
	var hurt_ok := false
	if below != Vector3.INF:
		for k in 3:
			isle.spawn_zombie("cult_worshipper", below + Vector3(k * 0.8, 0, 0))
		var target: Zombie = isle.zombies.back()
		var wait := CommanderKit.BARRAGE_DELAY + CommanderKit.BARRAGE_TIME
		target.root(wait + 2.0, true)
		var hp := target.hp
		var p_hp := isle.player.hp
		war.show_broadside(0, PackedVector3Array([target.position]))
		var field: CommandField = war.barrages.back() if not war.barrages.is_empty() else null
		check(field != null and field.kind == "gunship" and field.from_ship == war.ships[0], "a gunship's barrage is the Gunner's Last Command, its shells from the ship's guns")
		await frames(int((CommanderKit.BARRAGE_DELAY - 0.5) * Engine.physics_ticks_per_second))
		check(field != null and is_instance_valid(field) and field._warning.visible, "the ground is ringed and counted down before the shells come")
		await frames(int((CommanderKit.BARRAGE_TIME + 1.0) * Engine.physics_ticks_per_second))
		hurt_ok = not target.is_alive() or target.hp < hp
		check(isle.player.hp >= p_hp, "and it never hurts a player")
	check(hurt_ok, "the shells land on the tribes")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await _campanara_walk(isle)
	await _campanara_lift(isle, war)
	await _campanara_third_look(isle, war)
	await _campanara_fourth_look(isle, war)
	await _campanara_fifth_look(isle, war)
	_campanara_polish(isle, war)
	# The ferries (Mario, 21 Dec: "an airship to jump in every 30 s, and one some 15 s after the ship
	# reaches the beach"): the first hangs over the cove's beach about 15 s after the merchant grounds,
	# and at each stop one waits every FERRY_GAP.
	check(war.ferries.size() == CampanaWar.FERRIES.size() and war.ferries.size() * CampanaWar.FERRY_GAP == CampanaWar.FERRY_LOOP,
		"%d ferries share one loop, %d s apart" % [war.ferries.size(), roundi(CampanaWar.FERRY_GAP)])
	var first := CampanaWar.FERRY_START - CampanaWar.ARRIVAL_GROUND
	check(first >= 12.0 and first <= 18.0 and float(war.next_boarding("cove", CampanaWar.FERRY_START + 1.0)[0]) <= 0.0,
		"the first ferry hangs over the beach %d s after the merchant grounds" % roundi(first))
	var longest := 0.0
	for stop: String in ["cove", "stage"]:
		var t := CampanaWar.FERRY_START
		while t < CampanaWar.FERRY_START + CampanaWar.FERRY_LOOP * 2.0:
			longest = maxf(longest, float(war.next_boarding(stop, t)[0]))
			t += 0.5
	check(longest <= CampanaWar.FERRY_GAP, "at either stop, the next ferry is never more than %d s away (%.1f)" % [roundi(CampanaWar.FERRY_GAP), longest])
	# Aboard at the Boarding Stage, carried over the island, over the side under a canopy.
	var loop := CampanaWar.FERRY_START + CampanaWar.FERRY_LOOP * 2.0
	isle.director.elapsed = loop + CampanaWar.FERRY_STAGE_AT + 3.0
	await frames(2)
	isle.player.global_position = war.vespers.deck_transform() * Vector3(0, 0.3, 0)
	await frames(3)
	check(isle.player.aboard == war.vespers.index, "stepping onto a ferry's deck at the stage puts you aboard (dead %s, at %s, ship %s)" % [isle.player.dead, isle.player.global_position, war.vespers.global_position])
	isle.director.elapsed = loop + 77.0
	await frames(3)
	var ground := isle.ground_at(isle.player.global_position)
	check(isle.player.aboard == war.vespers.index and isle.player.global_position.y > ground + 15.0, "it carries you high over the island (%.0f m up)" % (isle.player.global_position.y - ground))
	var hud := Hud.new()
	hud.player = isle.player
	var layer := CanvasLayer.new()
	isle.add_child(layer)
	layer.add_child(hud)
	hud.size = Vector2(1280, 720)
	hud._layout()
	check(hud._can_leap() and hud._button_visible("leap") and not hud._button_visible("horse") and hud._button_glyph("leap") == "parachute",
		"a parachute button is there to leap with, and no other")
	# Mario (21 Dec): "the button to jump out of the ship overlaps the class ability buttons".
	var leap: Dictionary = hud._buttons["leap"]
	var crowded: Array[String] = []
	for b: String in hud._buttons:
		var other: Dictionary = hud._buttons[b]
		if b not in ["leap", "broadside", "land"] and not b.begins_with("pull_") and Vector2(other["pos"]).distance_to(leap["pos"]) < float(other["r"]) + float(leap["r"]) + 4.0:
			crowded.append(b)
	var mini := Rect2(hud.minimap.position, hud.minimap.size)
	check(crowded.is_empty() and not mini.grow(float(leap["r"])).has_point(leap["pos"]), "the leap button overlaps no other button and not the map (%s)" % ", ".join(crowded))
	layer.queue_free()
	isle.player.input_jump = true
	await frames(2)
	check(isle.player.aboard < 0 and isle.player.canopy, "a jump takes you over the side, and your canopy opens")
	var fell := false
	for i in int(25.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if isle.player.is_on_floor():
			fell = true
			break
	check(fell and not isle.player.dead and not isle.player.canopy, "you float down and land unhurt")
	# The ladder, let down over the cove's beach.
	isle.director.elapsed = loop + CampanaWar.FERRY_LOOP + 4.0
	await frames(2)
	check(war.vespers.ladder_down, "a ferry lets its ladder down over the beach")
	isle.player.global_position = war.vespers.deck_transform() * war.vespers.ladder_foot() + Vector3(0, 0.4, 0)
	await frames(3)
	check(isle.player.aboard == war.vespers.index and isle.player.deck_climb > 0.0, "grabbing the ladder starts the climb aboard")
	space.queue_free()
	await frames(2)
	Game.night_map = was_map
	Game.mode = was_mode

## Mario's first play of Campanara (20 Dec 2026): "small and unoriginal", so it became the Bell-Mountain.
## Every place up the mountain can be walked to from the cove; the Ram's road climbs it to the
## Carillon's door; the airships fly clear of the mountain and its city; the merchant ship's course
## keeps to open water until the cove.
func _campanara_mountain(isle: World, war: CampanaWar) -> void:
	var start: Vector3 = isle.start_spots[0] if not isle.start_spots.is_empty() else Vector3(-96, 2, 98)
	var seen := isle.grid.flood(start)
	var cut_off: Array[String] = []
	for t: Dictionary in isle.campana_towers:
		if not seen.has(isle.grid.nearest_free(isle.grid.to_cell(t["rope_at"]))):
			cut_off.append(str(t["title"]))
	if not seen.has(isle.grid.nearest_free(isle.grid.to_cell(isle.carillon["rope_at"]))):
		cut_off.append("the Carillon's door")
	for lift: Dictionary in isle.campana_lifts:
		for p: Vector3 in [lift["foot"], lift["landing"]]:
			if not seen.has(isle.grid.nearest_free(isle.grid.to_cell(p))):
				cut_off.append("a lift at %s" % p)
	check(cut_off.is_empty(), "from the cove every bell tower, every lift and the Carillon's door can be walked to (not: %s)" % ", ".join(cut_off))
	var crown: Vector3 = isle.carillon["at"]
	check(crown.y > 60.0 and float(isle.carillon["top"].y) > 100.0, "the Carillon stands on the Crown, %.0f m up, its spire at %.0f m" % [crown.y, isle.carillon["top"].y])
	var off_road: Array[String] = []
	for p: Vector3 in CampanaMind.RAM_PATH:
		if absf(isle.ground_at(p) - p.y) > 1.2 or not seen.has(isle.grid.nearest_free(isle.grid.to_cell(p))):
			off_road.append("%s (ground %.1f)" % [p, isle.ground_at(p)])
	check(off_road.is_empty(), "the Processional Way climbs the mountain to the Carillon on ground that can be walked (off: %s)" % ", ".join(off_road))
	check(isle.campana_lifts.size() == 4 and war._lifts.size() == 4 and isle.campana_lifts.all(func(l: Dictionary) -> bool: return float(l["rise"]) > 10.0),
		"four bell-lifts climb the tiers' walls")
	# Mario (20 Dec): "you can't walk on the front part of the ship". The deck runs into the bow.
	for ship: Airship in [war.merchant, war.vespers]:
		var bow := ship.deck_clamp(Vector3(0, 0, 100.0))
		check(bow.z > Airship.LENGTH[ship.kind] * 0.44, "%s's deck can be walked right into the bow (%.1f of %.1f m)" % [ship.title, bow.z, Airship.LENGTH[ship.kind] * 0.5])
	# Mario: "it's not clear where the bells are or what to do with them". Each tower has its beacon,
	# red while silent; the player is told the nearest silent one, how far, and to ring it at its rope.
	war._tick_bells(0.0)
	check(war._beacons.size() == CampanaWar.TOWERS and war._beacons[2].material_override == CampanaWar.beacon_material(true) and war._beacons[0].material_override == CampanaWar.beacon_material(false),
		"a beacon stands over every bell tower: red over a silent one, gold over one ringing")
	var told := war.hud_chips(isle.player).any(func(c: Array) -> bool: return str(c[0]).begins_with("Silent: "))
	check(told, "the screen names the nearest silent bell, how far it is and where its rope is")
	# The airships, round every route they fly, never touch the land or what is built on it.
	var space := isle.get_world_3d().direct_space_state
	var hits: Array[String] = []
	var shape := BoxShape3D.new()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1 | Terrain.LAYER
	var flights := [[war.ships[0], 0.0, 240.0], [war.ships[1], 0.0, CampanaWar.SMOKE_AT], [war.lauds, CampanaWar.LAUDS_AT + CampanaWar.LAUDS_IN, CampanaWar.LAUDS_AT + 120.0],
		[war.vespers, CampanaWar.FERRY_START + 13.0, CampanaWar.FERRY_START + 52.0], [war.vespers, CampanaWar.FERRY_START + 68.0, CampanaWar.FERRY_START + 87.0]]
	for f: Array in flights:
		var ship: Airship = f[0]
		var kind := ship.kind
		shape.size = Vector3(Airship.BEAM[kind] + 5.0, Airship.ENVELOPE_UP[kind] + 3.0, Airship.LENGTH[kind])
		var t: float = f[1]
		while t <= float(f[2]):
			var xf: Transform3D = ship.route.call(t)
			query.transform = Transform3D(xf.basis, xf.origin + xf.basis.y * (Airship.ENVELOPE_UP[kind] - 3.0) * 0.5)
			for hit: Dictionary in space.intersect_shape(query, 4):
				if not hit["collider"] is AnimatableBody3D:
					var what: Object = hit["collider"]
					var shape_at := Vector3.INF
					if what is CollisionObject3D:
						var owner_id := (what as CollisionObject3D).shape_find_owner(int(hit["shape"]))
						var owner := (what as CollisionObject3D).shape_owner_get_owner(owner_id)
						if owner is CollisionShape3D and (owner as CollisionShape3D).shape is BoxShape3D:
							shape_at = ((owner as CollisionShape3D).shape as BoxShape3D).size
						if owner is Node3D:
							shape_at = Vector3(shape_at.x, (owner as Node3D).global_position.y, shape_at.z) if shape_at != Vector3.INF else (owner as Node3D).global_position
					hits.append("%s at %.0f s over %s (%s at %s)" % [ship.title, t, xf.origin, what.get_class(), shape_at])
					break
			var gx := xf.origin
			if gx.y - 3.0 < isle.ground_at(gx) + 1.0:
				hits.append("%s at %.0f s in the ground at %s" % [ship.title, t, gx])
			t += 0.5
	check(hits.is_empty(), "the airships fly clear of the mountain, its houses and its towers (%d touches: %s)" % [hits.size(), ", ".join(hits.slice(0, 4))])
	var shallow: Array[String] = []
	for k in 41:
		var f := k / 40.0
		var p := CampanaWar.merchant_point(f)
		for side in [-1.0, 0.0, 1.0]:
			var q := p + Vector3(side * 3.5, 0, 0)
			if f < 0.9 and isle.ground_at(q) > Terrain.ISLE_SEA_Y - 2.4:
				shallow.append("%.2f %s (%.1f)" % [f, q, isle.ground_at(q)])
	check(shallow.is_empty(), "the merchant ship sails in over open water until the cove, never over a rock or a bank (%s)" % ", ".join(shallow.slice(0, 4)))


## Mario (20 Dec): "the ramp at the start is uneven, so you have to jump up it" (a barricade lay across
## the Kings' Stair, a colossus across the Town Ramp). Every way up from the plain, and the Town Ramp
## and the stair down into the Temple Court, walked end to end without a jump.
func _campanara_walk(isle: World) -> void:
	var p := isle.player
	var keep := p.global_position
	var blocked: Array[String] = []
	for road: String in ["KingsStair", "CoveRoad", "HarbourGate", "TribesRamp", "TownRamp", "CourtStair"]:
		var pts: Array = CampanaRoads.ROADS[road]
		p.global_position = (pts[0] as Vector3) + Vector3.UP * 0.5
		p.velocity = Vector3.ZERO
		var idx := 1
		var ticks := 0
		var last := p.global_position
		var stuck := 0
		while idx < pts.size() and ticks < Engine.physics_ticks_per_second * 40:
			var target: Vector3 = pts[idx]
			var to := Vector2(target.x - p.global_position.x, target.z - p.global_position.z)
			if to.length() < 1.5:
				idx += 1
				continue
			p.yaw = atan2(-to.x, -to.y)
			p.rotation.y = p.yaw
			p.input_move = Vector2(0, -1)
			p.input_jump = false
			await get_tree().physics_frame
			ticks += 1
			if ticks % (Engine.physics_ticks_per_second / 2) == 0:
				if p.global_position.distance_to(last) < 0.8:
					stuck += 1
				last = p.global_position
		p.input_move = Vector2.ZERO
		if idx < pts.size() or stuck > 0:
			blocked.append("%s (point %d of %d, held up %d times, at %s)" % [road, idx, pts.size(), stuck, p.global_position])
	check(blocked.is_empty(), "every ramp up the mountain can be walked end to end without a jump (not: %s)" % ", ".join(blocked))
	p.global_position = keep
	await frames(2)


## Mario's third look (21 Dec): the Carillon can be walked into and climbed; a tower can be climbed (a
## melee fighter can reach a Silencer); what a bell is worth; the tribes take bells back; the Armada goes
## where the war is; the messages are marked and kept clear of the minimap.
func _campanara_third_look(isle: World, war: CampanaWar) -> void:
	var p := isle.player
	var keep := p.global_position
	var walk := func(to: Vector3, seconds: float) -> bool:
		for i in int(seconds * Engine.physics_ticks_per_second):
			var d := Vector2(to.x - p.global_position.x, to.z - p.global_position.z)
			if d.length() < 0.5:
				p.input_move = Vector2.ZERO
				return true
			p.yaw = atan2(-d.x, -d.y)
			p.rotation.y = p.yaw
			p.input_move = Vector2(0, -1)
			await get_tree().physics_frame
		p.input_move = Vector2.ZERO
		return false
	# "The topmost temple has an opening you can see into but can't get through": its door is open,
	# through the tower into the nave, the stair up to the Clock Room and a ladder on to the belfry.
	var c := isle.carillon
	var xf := Transform3D(Basis(Vector3.UP, float(c["yaw"])), c["at"])
	p.global_position = (c["rope_at"] as Vector3) + Vector3.UP * 0.3
	await frames(2)
	var into: bool = await walk.call(xf * Vector3(0, 0, -20.0), 12.0)
	check(into, "the Carillon's door is open: you walk through its tower and down the nave (at %s)" % (xf.affine_inverse() * p.global_position))
	var climbs := isle.campana_climbs.filter(func(cl: Dictionary) -> bool: return int(cl["tower"]) == -1)
	check(climbs.size() == 1, "a ladder climbs from the Carillon's Clock Room to its belfry")
	# A bell tower's ladder: walk into it and climb, step into the belfry at the top, and down again.
	var ladder: Dictionary = isle.campana_climbs.filter(func(cl: Dictionary) -> bool: return int(cl["tower"]) == 1)[0]
	var t := war.tower(1)
	p.climbing = -1
	p.global_position = (ladder["foot"] as Vector3) + (ladder["out"] as Vector3) * 1.6 + Vector3.UP * 0.4
	await frames(10)
	await walk.call((ladder["foot"] as Vector3) - (ladder["out"] as Vector3) * 2.0, 2.0)
	check(p.climbing >= 0, "walking into a bell tower's ladder takes hold of it")
	for i in Engine.physics_ticks_per_second * 10:
		p.input_move = Vector2(0, -1)
		await get_tree().physics_frame
		if p.climbing < 0:
			break
	p.input_move = Vector2.ZERO
	await frames(20)
	var belfry := float((t["at"] as Vector3).y) + float(t["belfry"])
	check(p.climbing < 0 and absf(p.global_position.y - belfry) < 0.6 and p.global_position.distance_to(t["ladder_top"]) < 2.4,
		"climbed to the top, you stand in the belfry, within a blade's reach of where a Silencer muffles the bell (%.1f m)" % p.global_position.distance_to(t["ladder_top"]))
	var down: Vector3 = ladder["down"]
	p.yaw = atan2(-down.x, -down.z)
	p.rotation.y = p.yaw
	for i in Engine.physics_ticks_per_second * 10:
		p.input_move = Vector2(0, -1) if p.climbing < 0 else Vector2(0, 1)
		await get_tree().physics_frame
		if p.climbing < 0 and i > 30 and p.global_position.y < belfry - 4.0:
			break
	p.input_move = Vector2.ZERO
	check(absf(p.global_position.y - float((ladder["foot"] as Vector3).y)) < 0.8, "and walking out towards the ladder takes you back down it")
	# What a bell is worth: rung, the ringer is paid; the Armada musters at it; near it you heal and hit harder.
	var silent := -1
	for i in CampanaWar.TOWERS:
		if not war.ringing[i]:
			silent = i
			break
	var rope: Vector3 = war.tower(silent)["rope_at"]
	p.global_position = rope + Vector3.UP * 0.3
	await frames(3)
	var coins := Game.doubloons
	var allies := war.armada_alive()
	war.ring(silent)
	await frames(2)
	check(Game.doubloons == coins + CampanaWar.RING_DOUBLOONS, "ringing a bell pays its ringer %d doubloons" % CampanaWar.RING_DOUBLOONS)
	check(war.armada_alive() > allies, "and a squad of the Armada musters at its foot")
	check(isle.allies.any(func(a: Ally) -> bool: return a.kind in Ally.ARMADA and not a.dead and int(a.get_meta("tower", -1)) == silent and (a.get_meta("drop_to", a.global_position) as Vector3).distance_to(rope) < 14.0),
		"posted to guard that bell (coming down by canopy onto it), not to follow you")
	p.hp = p.max_hp() * 0.5
	var was := p.hp
	await frames(30)
	check(war.blessed and p.hp > was, "by a ringing bell you heal (%.0f to %.0f)" % [was, p.hp])
	check(is_equal_approx(p.m("melee_damage"), p.mods["melee_damage"] + CampanaWar.BLESS_DAMAGE), "and strike %d%% harder" % roundi(CampanaWar.BLESS_DAMAGE * 100.0))
	var strong := war.tribe_might()
	war.silence(silent)
	check(war.tribe_might() > strong, "each silent bell makes the tribes stronger (%.2f to %.2f)" % [strong, war.tribe_might()])
	war.ring(silent)
	# The tribes take bells back: a warband at an undefended rope cuts it.
	var target := -1
	for i in CampanaWar.TOWERS:
		if war.ringing[i] and i != silent:
			target = i
	p.global_position = keep
	await frames(3)
	var before := isle.zombies.size()
	war._send_party(target, 3, true)
	var party := isle.zombies.slice(before)
	check(party.size() >= 2 and party.all(func(z: Zombie) -> bool: return z.campana_rope == target and z.elite and z.hp > 0.0), "an elite warband rises, gilded, sent for a ringing bell's rope (%s)" % [party.map(func(z: Zombie) -> String: return "%d %s %.0f" % [z.campana_rope, z.elite, z.hp])])
	var trope: Vector3 = war.tower(target)["rope_at"]
	for a: Ally in isle.allies:
		if a.kind in Ally.ARMADA and a.global_position.distance_to(trope) < 12.0:
			a.global_position = keep # (nobody defends it, for this)
	for z: Zombie in party:
		z.position = trope + Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
	var cut := false
	for i in int((CampanaWar.RETAKE_TIME + 4.0) * Engine.physics_ticks_per_second):
		for a: Ally in isle.allies:
			if a.kind in Ally.ARMADA and not a.dead and a.global_position.distance_to(trope) < CampanaWar.RING_CLEAR + 1.0:
				a.global_position = keep
		await get_tree().physics_frame
		if not war.ringing[target]:
			cut = true
			break
	check(cut, "left alone at its rope, the warband cuts it and the bell falls silent")
	war.ring(target)
	for z: Zombie in party:
		z.campana_rope = -1
	# Messages: marked words are coloured and bold, and the chips keep clear of the minimap.
	var marked := EffectText.spans("[danger]Elite assault![/danger] They come")
	check(marked[0]["effect"] == "danger" and marked[0]["bold"] and EffectText.plain("[objective]Thaleon rings![/objective]") == "Thaleon rings!",
		"a banner's marked words are drawn in their colour and bold, and read without their marks")
	p.global_position = keep
	await frames(2)


## Mario's fourth look (21 Dec): the Armada stood still and did not fight; boarding the airships was
## unclear; the island felt empty; no artillery was seen.
func _campanara_fourth_look(isle: World, war: CampanaWar) -> void:
	var p := isle.player
	var keep := p.global_position
	# A crowd: Campanara's budget is CAMPANA_CROWD the usual, and starts fuller.
	isle.director.elapsed = 300.0
	var budget := isle.director.target_population()
	check(budget >= int(Game.max_live_zombies() * Director.CAMPANA_CROWD * 0.5), "the island fills with the tribes (%d at 5:00)" % budget)
	# Raids rise at the ringing bells, away from the players, and are never culled for being far off.
	var bell := -1
	for i in CampanaWar.TOWERS:
		if war.ringing[i]:
			bell = i
	p.global_position = Vector3(-128, isle.ground_at(Vector3(-128, 0, 60)) + 0.5, 60)
	await frames(2)
	var spot: Array = []
	for tries in 8:
		spot = war.raid_spot()
		if spot[0] != Vector3.INF:
			break
	check(spot[0] != Vector3.INF and war.ringing[int(spot[1])], "a raid rises by a ringing bell")
	for z: Zombie in isle.zombies.duplicate():
		z.release() # (only this raid on the island: the soldier is to go for it, not another)
	if spot[0] != Vector3.INF and isle.spawn_zombie("drowned_sailor", spot[0]):
		var raider: Zombie = isle.zombies.back()
		raider.campana_rope = int(spot[1])
		isle.director._clear_far_zombies()
		check(raider.active and raider in isle.zombies, "a raid far from the players is not recycled")
		# A marching soldier of the Armada goes for it, not for the player.
		var a := isle.spawn_garrison("armada_halberdier", -1, war.tower(int(spot[1]))["rope_at"], Vector3.INF)
		a.set_meta("tower", -1)
		var home := war.armada_home(a)
		check(home.distance_to(raider.position) < 1.0, "a marching soldier of the Armada makes for the tribes at a bell, not for you")
		var start := a.global_position
		await frames(Engine.physics_ticks_per_second * 2)
		check(a.global_position.distance_to(start) > 2.0 or a._foe != null, "and goes (%.1f m in 2 s)" % a.global_position.distance_to(start))
		raider.release()
		isle.remove_ally(a)
	# Guards: at most GUARDS at a bell; their spots stand on the bell's own ground.
	for a: Ally in isle.allies:
		if a.kind in Ally.ARMADA and int(a.get_meta("tower", -1)) >= 0:
			var t := war.tower(int(a.get_meta("tower")))
			var g := war.armada_home(a)
			check(absf(isle.terrain.height(g.x, g.z) - (t["rope_at"] as Vector3).y) < 2.0, "a guard's spot is on its bell's own ground")
			break
	# Boarding: the stage is marked on the map and on screen, and said on landing.
	check(isle.campana_stage.origin != Vector3.ZERO and war._stage_zone != null, "the Boarding Stage is ringed on the ground")
	p.global_position = keep
	await frames(2)


## Mario's fifth look (21 Dec 2026): the hill up from the beach still needed a jump; allies stood guard
## all night and were too many; other islands' bosses still spoke; the night was to be twelve minutes.
func _campanara_fifth_look(isle: World, war: CampanaWar) -> void:
	var p := isle.player
	var keep := p.global_position
	check(is_equal_approx(Game.night_length(), 720.0) and CampanaWar.FALL_BACK_AT < Game.night_length() and CampanaWar.LAUDS_AT < Game.night_length() - 60.0
		and CampanaWar.ELITE_AT.all(func(t: float) -> bool: return t < Game.night_length() - 30.0) and CampanaWar.ACTS.keys().all(func(m: int) -> bool: return m * 60.0 < Game.night_length()),
		"a night on Campanara lasts twelve minutes, and its acts, elite assaults and Lauds all come within it")
	# Up from the beach without a jump: every road off the plain starts at the plain's own height.
	var steps: Array[String] = []
	for road: String in ["KingsStair", "CoveRoad", "HarbourGate", "TribesRamp"]:
		var pts: Array = CampanaRoads.ROADS[road]
		var a: Vector3 = pts[0]
		var b: Vector3 = pts[1]
		var out := Vector3(a.x - b.x, 0, a.z - b.z).normalized()
		var last := isle.terrain.height(a.x + out.x * 6.0, a.z + out.z * 6.0)
		for k in range(5, -1, -1):
			var q := a + out * float(k)
			var h := isle.terrain.height(q.x, q.z)
			if absf(h - last) > 0.45:
				steps.append("%s at %d m: %.1f m" % [road, k, h - last])
			last = h
	check(steps.is_empty(), "the roads up from the plain begin at the plain, with no bank to jump (%s)" % ", ".join(steps))
	# Fewer of the Armada, and roaming: with nothing near and no raid, a marching soldier patrols
	# elsewhere rather than standing at its bell.
	check(CampanaWar.ARMADA_MOST <= 8 and CampanaWar.GUARDS == 1, "fewer of the Armada, and one guard to a bell")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	var bell := war.tower(0)
	var soldier := isle.spawn_garrison("armada_musketeer", -1, bell["rope_at"], Vector3.INF)
	soldier.set_meta("tower", -1)
	var goal := war.armada_home(soldier)
	check(goal != Vector3.INF and Vector2(goal.x - soldier.position.x, goal.z - soldier.position.z).length() > 8.0, "a soldier with nothing to fight goes on patrol (to %s)" % goal)
	isle.remove_ally(soldier)
	# Reinforcements come down from the airships under canopies.
	for a: Ally in isle.allies.duplicate():
		if a.kind in Ally.ARMADA:
			isle.remove_ally(a)
	war._muster_at(0, "armada_halberdier")
	var dropped: Ally = null
	for a: Ally in isle.allies:
		if a.kind in Ally.ARMADA and a.has_meta("drop_to"):
			dropped = a
	var high := dropped != null and dropped.has_meta("drop_to") and dropped.global_position.y > isle.ground_at(dropped.global_position) + 10.0
	await frames(3)
	check(high and dropped._canopy != null and dropped._canopy.visible, "a soldier mustering drops from an airship, its canopy open (%s)" % [dropped.global_position if dropped else "none mustered"])
	var landed := false
	for i in Engine.physics_ticks_per_second * 30:
		await get_tree().physics_frame
		if dropped and not dropped.has_meta("drop_to"):
			landed = true
			break
	await frames(2)
	check(landed and not dropped._canopy.visible and dropped.global_position.distance_to(bell["rope_at"]) < 14.0, "and lands by its bell, the canopy gone")
	if dropped:
		isle.remove_ally(dropped)
	# Other islands' champions say nothing here; Campanara's own still do.
	isle.director.banner = ""
	isle.director.enemy_banner("The Harbourmaster rings his bell", 3.0)
	var quiet := isle.director.banner == ""
	isle.director.enemy_banner("The Ram falls", 3.0, 0, "godsbreaker_ram")
	check(quiet and isle.director.banner == "The Ram falls", "other islands' bosses are not announced on Campanara; its own are")
	isle.director.banner = ""
	p.global_position = keep
	await frames(2)


## The polish after Mario's fifth look (21 Dec 2026): the island's pieces merged into few meshes
## without losing any that move; the land baked faster with the same shape; the buildings' floors kept
## clear of plants.
## What a wall is made of is told by its colour, or by whoever builds it (Grain, DEC-055).
func _grain() -> void:
	for said: Array in [[MapBuilder.BEAM, Grain.WOOD], [MapBuilder.FORT_PLANK, Grain.WOOD], [MapBuilder.PLASTER, Grain.PLASTER], [MapBuilder.CASTLE_STONE, Grain.STONE], [CampanaCity.ASHLAR, Grain.STONE], [CampanaCity.RENDERS[3], Grain.PLASTER],
			[CampanaBuilder.BRICK, Grain.BRICK], [CampanaBuilder.BRASS, Grain.NONE], [MapAlhora.OCHRE, Grain.PLASTER], [MapAlhora.CEDAR, Grain.WOOD], [Color(0.2, 0.4, 0.15), Grain.NONE], [Color(1.0, 0.74, 0.4), Grain.NONE]]:
		check(Grain.of(said[0]) == said[1] and Grain.of((said[0] as Color).darkened(0.08)) in [said[1], Grain.WOOD if said[1] == Grain.WOOD else said[1]], "%s is taken for what it is (%d)" % [said[0], Grain.of(said[0])])
	var kind_of := func(m: Mesh, facing: Vector3) -> Array:
		var a := m.surface_get_arrays(0)
		for i in (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).size():
			if a[Mesh.ARRAY_NORMAL][i].dot(facing) > 0.9:
				var code := roundi(a[Mesh.ARRAY_COLOR][i].a * 255.0)
				return [code >> 5, code & 31] if code < 255 else [0, 0]
		return [-1, 0]
	check(kind_of.call(LowPoly.built().box(Vector3.ZERO, Vector3(8, 4, 0.5), MapBuilder.CASTLE_STONE).commit(), Vector3.BACK) == [Grain.BLOCKS, 0], "a great stone wall is laid in blocks")
	check(kind_of.call(LowPoly.built().box(Vector3.ZERO, Vector3(0.6, 0.6, 0.6), MapBuilder.CASTLE_STONE).commit(), Vector3.BACK) == [Grain.STONE, 0], "and one stone is one stone")
	check(kind_of.call(LowPoly.built().box(Vector3.ZERO, Vector3(0.2, 3, 0.2), MapBuilder.BEAM).commit(), Vector3.BACK) == [Grain.WOOD, 16], "a post's grain runs up it")
	check(kind_of.call(LowPoly.built().box(Vector3.ZERO, Vector3(3, 0.2, 0.2), MapBuilder.BEAM).commit(), Vector3.BACK) == [Grain.WOOD, 0], "a beam's along it")
	check(kind_of.call(LowPoly.new().box(Vector3.ZERO, Vector3(3, 0.2, 0.2), MapBuilder.BEAM).commit(), Vector3.BACK) == [0, 0], "and what is not a building has none")


func _campanara_polish(isle: World, war: CampanaWar) -> void:
	var meshes := isle.get_children().filter(func(n: Node) -> bool: return n.get_class() == "MeshInstance3D" and (n as MeshInstance3D).visibility_range_end == 0.0 and (n as MeshInstance3D).visibility_range_begin == 0.0)
	# Its ramparts stop a body, at the foot and at the parapet, and nobody plans a way through them (LL-125).
	var land := isle.terrain
	var ops := CampanaCity._rim_openings(MapBuilder.new(isle, land))
	var space := isle.get_world_3d().direct_space_state
	var push := PhysicsShapeQueryParameters3D.new()
	push.shape = CapsuleShape3D.new()
	(push.shape as CapsuleShape3D).radius = 0.35
	(push.shape as CapsuleShape3D).height = 1.75
	push.collision_mask = 1 | Terrain.LAYER | Terrain.BARRIER
	var tried := [0, 0]
	var through := [0, 0]
	for line: PackedVector2Array in CampanaCity._wall_lines(land, float(land.half_extent)):
		for r: Array in CampanaCity._wall_runs(land, line, []):
			for k in range(3, r.size() - 3, 6):
				var s: Dictionary = r[k]
				if float(s["hi"]) - float(s["lo"]) < 3.2:
					continue
				var out := Vector3((s["out"] as Vector2).x, 0, (s["out"] as Vector2).y)
				var rim := CampanaCity._on_wall(s, s["hi"])
				var foot := CampanaCity._on_wall(s, float(s["lo"]) + 1.0) + out * 2.5
				foot.y = land.height(foot.x, foot.z) + 0.95
				var behind := rim - out * 2.2
				behind.y = land.height(behind.x, behind.z) + 0.95
				var has_parapet: bool = absf(land.ground_height(rim.x - out.x * 3.5, rim.z - out.z * 3.5) - float(s["hi"])) < 0.5 and not [r[k - 1], s, r[k + 1]].any(func(n: Dictionary) -> bool: return CampanaCity._in_opening(ops, CampanaCity._on_wall(n, n["hi"]), land)) and absf(behind.y - 0.95 - float(s["hi"])) < 0.5
				for side in 2:
					if side == 0 and absf(foot.y - 0.95 - float(s["lo"])) > 1.0 or side == 1 and not has_parapet:
						continue
					push.transform.origin = foot if side == 0 else behind
					push.motion = Vector3.ZERO
					if not space.intersect_shape(push, 1).is_empty():
						continue
					push.motion = out * (-4.0 if side == 0 else 3.0)
					tried[side] += 1
					if push.motion.length() * space.cast_motion(push)[0] > (2.6 if side == 0 else 2.2):
						through[side] += 1
	check(tried[0] > 60 and tried[1] > 30 and through[0] == 0 and through[1] <= 1, "nobody walks through a rampart (%d of %d) or out through its parapet (%d of %d)" % [through[0], tried[0], through[1], tried[1]])
	check(meshes.size() < 300, "the island's pieces are merged into few meshes (%d seen from anywhere, once nearly 600)" % meshes.size())
	var alive := true
	for t: Dictionary in isle.campana_towers:
		for v: Variant in t.values():
			if v is Object and not is_instance_valid(v):
				alive = false
	for v: Variant in isle.carillon.values():
		if v is Array:
			for e: Variant in v:
				if e is Object and not is_instance_valid(e):
					alive = false
		elif v is Object and not is_instance_valid(v):
			alive = false
	check(alive and war._jacks.all(func(j: Node3D) -> bool: return is_instance_valid(j) and j.is_inside_tree()), "and every bell, hand and jacquemart that moves is still its own")
	# The land's pads, weighed by the squares they reach, shape it exactly as weighing them all did.
	var t := isle.terrain
	var kept: Dictionary = t._pad_cells.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var worst := 0.0
	for i in 300:
		var x := rng.randf_range(-150.0, 150.0)
		var z := rng.randf_range(-150.0, 150.0)
		t._pad_cells = kept
		var quick := t._shape(x, z)
		t._pad_cells = {}
		worst = maxf(worst, absf(quick - t._shape(x, z)))
	t._pad_cells = kept
	check(worst < 0.0001, "the land baked by squares has the very shape it had (%.5f m apart at most)" % worst)
	# The walls face the hill: hardly any land too steep to walk is left without masonry over it.
	var faced := {}
	for line in CampanaCity._wall_lines(t, 118.0):
		for run: Array in CampanaCity._wall_runs(t, line, []):
			for s: Dictionary in run:
				for f: float in [0.0, 0.5, 1.0]:
					faced[Vector2i((((s["p"] as Vector2) + (s["out"] as Vector2) * lerpf(s["rim"], s["foot"], f)) / 2.0).floor())] = true
	var steep := 0
	var bare := 0
	for x in range(-108, 109):
		for z in range(-108, 109):
			var slope := Vector2(t.ground_height(x + 1.0, z) - t.ground_height(x - 1.0, z), t.ground_height(x, z + 1.0) - t.ground_height(x, z - 1.0)) * 0.5
			if slope.length() < 1.3 or not CampanaCity.is_city(x, z, t.ground_height(x, z) + 2.0):
				continue
			steep += 1
			var c := Vector2i((Vector2(x, z) / 2.0).floor())
			var ok := false
			for i in range(-1, 2):
				for j in range(-1, 2):
					ok = ok or faced.has(c + Vector2i(i, j))
			if not ok:
				bare += 1
	check(steep > 1000 and bare < steep * 0.01, "the city's walls face its hill (%d of %d steep spots bare)" % [bare, steep])
	# Nothing grows through a house's floor: every townhouse reserves its floor from the plants.
	var house := MapCampana.new()
	house.kind = "townhouse"
	house.size = 6.0
	house.wide = 7.0
	check(house.plant_rooms().size() == 1 and (house.plant_rooms()[0][1] as Vector2).is_equal_approx(Vector2(3.0, 3.5)), "a townhouse keeps its floor clear of plants")
	house.free()


## A bell-lift carries you from its foot up the wall to its landing. You walk in without hopping (Mario,
## 21 Dec: "when you go into a lift, you auto-jump"), and its ends stay open, so you can walk or jump
## into it while it moves ("you can't jump into it while it moves").
func _campanara_lift(isle: World, war: CampanaWar) -> void:
	var lift: Dictionary = war._lifts[0]
	var rise: float = lift["rise"]
	var travel := rise / CampanaWar.LIFT_SPEED
	var period := 2.0 * (CampanaWar.LIFT_WAIT + travel)
	var base := period * 20.0 + 1.0 - float(lift["phase"])
	isle.director.elapsed = base
	await frames(3)
	var foot: Vector3 = lift["foot"]
	var basis: Basis = lift["basis"]
	var p := isle.player
	var dt := 1.0 / Engine.physics_ticks_per_second
	# Walking in from the open end, the auto-jump on: in, without a hop.
	var was_auto := Game.auto_jump
	Game.auto_jump = true
	var outside := foot + basis * Vector3(0, 0, -(CampanaCity.LIFT_HALF + 1.6))
	p.global_position = Vector3(outside.x, isle.ground_at(outside) + 0.1, outside.z)
	p.velocity = Vector3.ZERO
	var hopped := false
	p.look_at(Vector3(foot.x, p.global_position.y, foot.z), Vector3.UP)
	p.yaw = p.rotation.y
	for i in int(1.2 / dt):
		p.input_move = Vector2(0, -1)
		await get_tree().physics_frame
		if p.velocity.y > 3.0:
			hopped = true
	p.input_move = Vector2.ZERO
	var inside := Vector2(p.global_position.x - foot.x, p.global_position.z - foot.z).length() < CampanaCity.LIFT_HALF
	check(not hopped, "walking into a bell-lift's cage does not make you hop (in: %s)" % inside)
	p.global_position = foot + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	await frames(2)
	for i in int((CampanaWar.LIFT_WAIT + travel + 1.5) / dt):
		isle.director.elapsed += dt
		await get_tree().physics_frame
	var up := p.global_position.y - foot.y
	check(absf(up - rise) < 1.0 and Vector2(p.global_position.x - foot.x, p.global_position.z - foot.z).length() < CampanaCity.LIFT_HALF,
		"a bell-lift carries you %.1f m up its wall to the landing (%.1f m)" % [up, rise])
	# Coming down, with you jumping in from an end as it passes: aboard, and carried down.
	isle.director.elapsed = base + CampanaWar.LIFT_WAIT * 2.0 + travel + travel * 0.75
	await frames(2)
	var body: AnimatableBody3D = lift["body"]
	var floor_y := body.global_position.y
	var end := body.global_position + basis * Vector3(0, 0, -(CampanaCity.LIFT_HALF + 0.7))
	p.global_position = Vector3(end.x, floor_y + 0.9, end.z)
	p.look_at(Vector3(body.global_position.x, p.global_position.y, body.global_position.z), Vector3.UP)
	p.yaw = p.rotation.y
	p.velocity = basis * Vector3(0, 0, 3.0)
	var got_in := false
	for i in int(1.0 / dt):
		isle.director.elapsed += dt
		p.input_move = Vector2(0, -1)
		await get_tree().physics_frame
		if Vector2(p.global_position.x - body.global_position.x, p.global_position.z - body.global_position.z).length() < CampanaCity.LIFT_HALF - 0.2 and absf(p.global_position.y - body.global_position.y) < 0.6:
			got_in = true
	p.input_move = Vector2.ZERO
	check(got_in, "you can jump into a bell-lift while it moves")
	Game.auto_jump = was_auto
	p.global_position = foot + basis * Vector3(0, 0, -6.0) + Vector3(0, 1.0, 0)
	p.global_position.y = isle.ground_at(p.global_position) + 0.1
	await frames(2)


func _selva_kept() -> void:
	var was_map := Game.night_map
	var was_mode := Game.mode
	Game.night_map = "selvaria"
	Game.mode = Game.Mode.NIGHT
	var built := func() -> Dictionary:
		var space := SubViewport.new()
		space.own_world_3d = true
		add_child(space)
		var isle := World.new()
		space.add_child(isle)
		var t0 := Time.get_ticks_msec()
		isle.setup(Game.Mode.NIGHT)
		var ms := Time.get_ticks_msec() - t0
		var floor_verts := 0
		var near := 0
		var far := 0
		var near_tris := 0
		var far_tris := 0
		var plain := 0
		var plain_tris := 0
		for n: Node in isle.get_children():
			var level := int(n.get_meta("trees", -1))
			if n is MeshInstance3D and n.has_meta("herbs"):
				floor_verts += (n as MeshInstance3D).mesh.surface_get_array_len(0)
			elif level == 1:
				far += 1
				far_tris += (n as MeshInstance3D).mesh.surface_get_array_len(0)
			elif level == 2:
				plain += 1
				plain_tris += (n as MeshInstance3D).mesh.surface_get_array_len(0)
			elif level == 0:
				near += (n as MultiMeshInstance3D).multimesh.instance_count
				near_tris += (n as MultiMeshInstance3D).multimesh.mesh.surface_get_array_len(0) * (n as MultiMeshInstance3D).multimesh.instance_count
		var out := {"ms": ms, "floor": floor_verts, "near": near, "far": far, "near_tris": near_tris, "far_tris": far_tris, "plain": plain, "plain_tris": plain_tris, "thickets": isle.thickets.size()}
		space.queue_free()
		return out
	FontaFlora.forget_planting()
	var first: Dictionary = built.call()
	await frames(2)
	var second: Dictionary = built.call()
	await frames(2)
	check(first["floor"] > 0 and second["floor"] == first["floor"] and second["thickets"] == first["thickets"],
		"a second world places the first's forest floor again, thickets and all (%d vertices)" % first["floor"])
	check(int(second["ms"]) * 2 < int(first["ms"]), "and builds in well under half the time (%d ms, the first %d ms)" % [second["ms"], first["ms"]])
	check(first["near"] > 100 and first["far"] > 30 and first["far"] == first["plain"] and second["near"] == first["near"] and second["far_tris"] == first["far_tris"]
		and float(first["far_tris"]) < float(first["near_tris"]) * 0.35 and float(first["plain_tris"]) < float(first["far_tris"]) * 0.6,
		"%d trees in %d squares, each one mesh with %.0f%% of their triangles past %.0f m and %.0f%% past %.0f m" % [first["near"], first["far"],
			100.0 * float(first["far_tris"]) / maxf(1.0, float(first["near_tris"])), SelvaFlora.TREE_NEAR[Game.quality], 100.0 * float(first["plain_tris"]) / maxf(1.0, float(first["near_tris"])), SelvaFlora.TREE_FAR[Game.quality]])
	# A kept planting expected, but not there (the land changed): the thickets left for it are planted.
	FontaFlora._memo.clear()
	var third: Dictionary = built.call()
	await frames(2)
	check(third["floor"] == first["floor"], "when the kept planting turns out not to fit, the thickets left for it are planted after all")
	Game.night_map = was_map
	Game.mode = was_mode


## Mario's first play of Selvaria (8 Dec 2026): you wade in its water as in the Village's river; a
## crowd of one kind is heard once in a while, not every few seconds; banners wrap onto lines;
## Venadora stamps whoever is close and bounds clear of what holds her up.
func _selva_fixes(isle: World) -> void:
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	var you := isle.player
	# The lake and the stream.
	var lake := Vector3(-64, 0, -56)
	you.global_position = Vector3(lake.x, isle.ground_at(lake), lake.z)
	var deep := you.is_wading()
	var dry := Vector3(-30, 0, -70)
	you.global_position = Vector3(dry.x, isle.ground_at(dry), dry.z)
	check(deep and not you.is_wading() and isle.terrain.water_top(lake.x, lake.z) > isle.ground_at(lake), "you wade in Selvaria's lake, and not on dry land")
	var brook := Vector3(16, 0, -39)
	you.global_position = Vector3(brook.x, isle.ground_at(brook), brook.z)
	var flow := isle.terrain.water_flow(brook.x, brook.z)
	check(you.is_wading() and flow.x > 0.5, "and in its stream, which carries you downstream")
	var lakes := 0
	for m: ShaderMaterial in isle.lit_waters:
		lakes += int(m.shader.resource_path.ends_with("selva_water.gdshader"))
	check(lakes >= 2, "its water brightens with the dawn")
	var grunt: Zombie = null
	var at := Vector3(4, 0, 80)
	at.y = isle.ground_at(at)
	if isle.spawn_zombie("trophy_thrall", at):
		grunt = isle.zombies.back()
	if grunt:
		isle.voiced.clear()
		grunt._say("thrall_voice", -6.0)
		var first := float(isle.voiced.get("thrall_voice", -INF))
		isle.voiced["thrall_voice"] = isle.now
		var said := isle.now
		grunt._say("thrall_voice", -6.0)
		check(first == said and float(isle.voiced["thrall_voice"]) == said, "a crowd of Thralls is heard once in %.1f s, not each of them in turn" % Zombie.VOICE_GAP)
		grunt.release()
	# Banners wrap onto lines, the second part smaller, rather than shrinking to one long line.
	var lines := Hud.lay_banner(UiTheme.title_font(), "Venadora flees to the Heart Oak\nCatch her before she heals", 600.0)
	check(lines.size() >= 2 and int(lines[0][1]) >= 34 and int(lines.back()[1]) < int(lines[0][1]), "a banner wraps onto lines at a readable size (%d lines)" % lines.size())
	# Venadora: close in, she stamps; held up, she bounds clear.
	var v_at := isle.heart_oak_at + Vector3(16, 0, 4)
	v_at.y = isle.ground_at(v_at)
	isle.spawn_zombie("venadora", v_at)
	var god: Zombie = isle.zombies.back()
	god.set_physics_process(false)
	var vm := god.mesenlla_mind as VenaMind
	vm._risen = true
	vm._cool_stamp = 0.0
	vm.cooldown = 99.0
	you.global_position = god.position + Vector3(2.0, 0, 0)
	you.dead = false
	vm.tick(god, you, you.global_position, 2.0, 0.01)
	check(vm.phase == "stamp" and isle.mist_seals.any(func(m: MistSeal) -> bool: return m.source_id == god.net_id and is_equal_approx(m.radius, VenaMind.STAMP_REACH)), "Venadora stamps whoever comes within %.1f m" % VenaMind.STAMP_REACH)
	vm._done(god)
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	var from := god.position
	var leapt := vm._bound(god, from + Vector3(0, 0, 20))
	for k in 60:
		if vm.phase != "bound":
			break
		vm.tick(god, you, you.global_position, 2.0, 1.0 / 60.0)
	check(leapt and Vector2(god.position.x - from.x, god.position.z - from.z).length() > VenaMind.BOUND_REACH * 0.8 and vm.phase == "", "held up, she bounds %.0f m clear" % VenaMind.BOUND_REACH)
	vm.cooldown = 0.0
	you.global_position = god.position + Vector3(10.0, 0, 0)
	vm._cool_stamp = 99.0
	vm._cool_charge = 99.0
	vm._cool_snare = 99.0
	vm._cool_call = 99.0
	vm._cool_green = 99.0
	vm.cooldown = 99.0
	var was := god.position
	god.set_physics_process(true)
	for k in 60:
		await get_tree().physics_frame
	god.set_physics_process(false)
	var away := Vector2(god.position.x - you.global_position.x, god.position.z - you.global_position.z).length() - Vector2(was.x - you.global_position.x, was.z - you.global_position.z).length()
	check(away < 1.0 and Vector2(god.position.x - was.x, god.position.z - was.z).length() > 1.0, "within her range she circles you, not backing straight off (%.1f m further)" % away)
	god.release()
	await get_tree().process_frame


## Bots on Selvaria (step 9, SelvaBot): they leave the White Hart and a calm sow's family be, cut a
## snared or ticked friend free first, fetch trophies and carry them to the gate, wait at the lit lodge,
## mend there when hurt, run after Venadora's flight, and meet a charge on the Boar Spear.
func _selva_bots(isle: World) -> void:
	isle.director.set_process(false)
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	for k: Pickup in isle.pickups.duplicate():
		isle.remove_pickup(k)
	await get_tree().process_frame
	var you := isle.player
	var spots := isle.tree_spots.duplicate()
	isle.tree_spots.clear()
	var at := Vector3(4, 0, 80)
	at.y = isle.ground_at(at)
	var info := {"name": "Woodward", "class": "infantry", "team": 0}
	var body := Avatar.new(isle, Net.BOT_BASE + 92, info)
	isle.add_child(body)
	var bot := BotPlayer.new(isle, body, info)
	isle.add_child(bot)
	await frames(3)
	bot.set_physics_process(false)
	bot.pawn.set_physics_process(false)
	var me := bot.pawn
	var stand := func(spot: Vector3) -> void:
		me.global_position = Vector3(spot.x, isle.ground_at(spot) + 0.05, spot.z)
	stand.call(at)
	var place := func(kind: String, off: Vector3) -> Zombie:
		var spot := at + off
		spot.y = isle.ground_at(spot)
		if not isle.spawn_zombie(kind, spot):
			return null
		var z: Zombie = isle.zombies.back()
		z.set_physics_process(false)
		return z
	var clear := func() -> void:
		for z: Zombie in isle.zombies.duplicate():
			z.release()
		for seal: MistSeal in isle.mist_seals.duplicate():
			seal.fizzle()
	# The White Hart is left be, and whatever is beyond it fought.
	var hart: Zombie = place.call("white_hart", Vector3(0, 0, -6))
	bot._decide()
	check(hart != null and bot._target == null, "a bot leaves the White Hart be")
	var beater: Zombie = place.call("selva_beater", Vector3(1, 0, -12))
	bot._decide()
	check(bot._target == beater, "and fights whatever is beyond it")
	clear.call()
	await get_tree().process_frame
	# A calm sow's family: kept clear of, never struck. Raging, she is fought.
	var sow: Zombie = place.call("bristle_sow", Vector3(0, 0, -12))
	var piglet: Zombie = place.call("tuskling", Vector3(2, 0, -9))
	var sm := sow.mesenlla_mind as SelvaWildMind
	(piglet.mesenlla_mind as SelvaWildMind).mother = sow
	sm.litter.append(piglet)
	sm.rage_left = 0.0
	bot._decide()
	check(bot._target == null and isle.ground_shunned(sow.position + Vector3(SelvaBot.SOW_BERTH - 1.0, 0, 0)) and not isle.ground_shunned(sow.position + Vector3(SelvaBot.SOW_BERTH + 1.0, 0, 0)),
		"a calm sow and her litter are left be, and kept %.1f m clear of" % SelvaBot.SOW_BERTH)
	stand.call(sow.position + Vector3(4, 0, 0))
	bot._decide()
	check(bot._errand == "evacuate" and Vector2(bot._goal.x - sow.position.x, bot._goal.z - sow.position.z).length() > SelvaBot.SOW_BERTH, "a bot that finds itself near her backs off")
	stand.call(at)
	sm.rage_left = 5.0
	bot._decide()
	check(bot._target == sow and not isle.ground_shunned(sow.position + Vector3(4, 0, 0)), "raging, she is fought, though never her litter")
	clear.call()
	await get_tree().process_frame
	# A friend snared, or ticked: cut free before anything else in sight, unless something is at its throat.
	stand.call(at)
	you.dead = false
	you.global_position = Vector3(at.x - 3.0, isle.ground_at(at + Vector3(-3, 0, -14)), at.z - 14.0)
	var snare: Zombie = place.call("springbough", Vector3(-3, 0, -14))
	beater = place.call("selva_beater", Vector3(2, 0, -7))
	(snare.mesenlla_mind as SelvaMind).held = you
	bot._decide()
	check(bot._target == snare, "a bot goes to cut down a snared friend before the Beater nearer it")
	beater.position = me.global_position + Vector3(0, 0, -2.0)
	bot._decide()
	check(bot._target == beater, "but first whatever is at its throat")
	(snare.mesenlla_mind as SelvaMind).held = null
	beater.position = at + Vector3(2, 0, -7)
	var tick: Zombie = place.call("bloodtick", Vector3(-3, 1.2, -14))
	var tm := tick.mesenlla_mind as SelvaWildMind
	tm.phase = "latched"
	tm.held = you
	bot._decide()
	check(bot._target == tick, "and to strike a Bloodtick off a friend's back")
	tm.phase = "ground"
	tm.held = null
	clear.call()
	await get_tree().process_frame
	# Trophies: fetched, and carried to the gate, which hangs them.
	var hall := isle.selva_hall
	var hall_was := [hall.hung, hall.open]
	hall.hung = 0
	hall.open = false
	stand.call(at)
	var lie := at
	for off: Vector3 in [Vector3(4, 0, 0), Vector3(-4, 0, 0), Vector3(0, 0, 4), Vector3(0, 0, -4), Vector3(3, 0, 3)]:
		if isle.in_reach(at + off):
			lie = at + off
			break
	var trophy := isle.spawn_pickup_at(lie, Pickup.Kind.TROPHY, "trophy")
	bot._decide()
	check(bot._item == trophy and bot._errand == "item", "a bot fetches a Thrall's trophy")
	isle.remove_pickup(trophy)
	me.trophies = 1
	bot._decide()
	check(bot._errand == "trophy" and bot._goal.distance_to(hall.hang_spot()) < 0.1, "and carries it to the Trophy Hall's gate")
	stand.call(hall.hang_spot())
	hall._physics_process(SelvaHall.HANG_EVERY + 0.1)
	check(hall.hung == 1 and me.trophies == 0, "where it is hung")
	hall.hung = hall_was[0]
	hall.open = hall_was[1]
	# The lit lodge: with nobody to follow it waits there; hurt or ticked, it goes to mend.
	var lodge := isle.selva_hunt.lit_lodge()
	check(not lodge.is_empty(), "(a lodge is lit)")
	if not lodge.is_empty():
		var hearth: Vector3 = lodge["at"]
		isle.selva_hunt.kindle = 0.0 # (its fire not yet caught)
		stand.call(at)
		bot._decide()
		check(bot._errand == "lodge" and bot._has_goal and bot._goal.distance_to(hearth) < 0.1, "a bot with nobody to follow goes to the lit lodge")
		stand.call(hearth + Vector3(1.5, 0, 0))
		bot._decide()
		check(bot._errand == "lodge" and not bot._has_goal, "and waits there")
		check(not isle.selva_hunt.kindled() and bot._goal.distance_to(hearth) < 0.1, "(its fire not yet caught: the bot waits at the hearth, near enough to kindle it)")
		isle.selva_hunt.kindle = 1.0
		me.hp = me.max_hp() * 0.5
		isle.selva_hunt._physics_process(1.0)
		check(me.hp > me.max_hp() * 0.5 and me.sanctuary_left > 0.0, "mending, as a person does (the hunt ticks the host's bots, LL-042)")
		me.hp = me.max_hp()
		stand.call(hearth + Vector3(SelvaBot.LODGE_GO - 10.0, 0, 0))
		me.hp = me.max_hp()
		check(SelvaBot.lodge_goal(isle, me, false) == Vector3.INF, "while it is well, it keeps to whoever it follows")
		me.hp = me.max_hp() * (SelvaBot.HURT - 0.1)
		var hurt_goes := SelvaBot.lodge_goal(isle, me, false) != Vector3.INF
		me.hp = me.max_hp()
		me.tick_on = 1
		check(hurt_goes and SelvaBot.lodge_goal(isle, me, false) != Vector3.INF, "hurt below %d%%, or with a tick on its back, it goes to mend" % int(SelvaBot.HURT * 100.0))
		me.tick_on = 0
	# Venadora's flight: after her, seen or not.
	stand.call(at)
	var god: Zombie = place.call("venadora", Vector3(0, 0, -(BotPlayer.GOD_SIGHT + 10.0)))
	var vm := god.mesenlla_mind as VenaMind
	vm.phase = ""
	bot._decide()
	var unseen := bot._target != god
	vm.phase = "flee"
	bot._decide()
	check(unseen and bot._target == god, "when Venadora flees for the Heart Oak, a bot runs after her, though she is out of its sight")
	vm.phase = ""
	clear.call()
	await get_tree().process_frame
	# Rings strike the host's bots as they do people (LL-042), and bots step out of them.
	stand.call(at)
	beater = place.call("selva_beater", Vector3(0, 0, -8))
	var ring := MistSeal.create(isle, me.global_position + Vector3(0.8, 0, 0), 2.5, 0.0, 1.0, 10.0, beater.net_id, MistSeal.Style.QUAKE)
	bot._target = null
	bot._decide_goal()
	check(bot._errand == "dodge" and not ring.contains(bot._goal) and bot._goal.distance_to(me.global_position) < ring.radius + BotPlayer.RING_CLEAR + 1.0,
		"a bot in a ring about to land steps out of it, the short way")
	me.hp = me.max_hp()
	ring.strike()
	check(me.hp < me.max_hp(), "and one that stays in it is struck (%.0f taken)" % (me.max_hp() - me.hp))
	me.hp = me.max_hp()
	me.frozen_left = 0.0
	clear.call()
	await get_tree().process_frame
	# A charge met on the Boar Spear: once its tell has shown for the bot's thinking time.
	stand.call(at)
	me.give_weapon(WeaponDefs.BOAR_SPEAR)
	if me.weapon_id() == WeaponDefs.BOAR_SPEAR and me.slots[1 - me.current] != null:
		me.switch_weapon()
	var held_first := me.weapon_id()
	var charger: Zombie = place.call("selva_beater", Vector3(0, 0, -8))
	me.yaw = PI
	me.rotation.y = PI
	var seal := MistSeal.create(isle, me.global_position, 1.5, 0.0, 1.0, 10.0, charger.net_id, MistSeal.Style.DRIVE)
	bot._has_goal = false
	bot._target = null
	bot._act(0.01)
	var waited := me.weapon_id() == held_first
	seal.elapsed = float(BotPlayer.SMARTS[clampi(Game.difficulty, 0, 2)]["think"]) * SelvaBot.BRACE_AFTER + 0.01
	bot._act(0.01)
	check(held_first != WeaponDefs.BOAR_SPEAR and waited and me.weapon_id() == WeaponDefs.BOAR_SPEAR and BoarSpear.meets(me, charger),
		"a bot carrying the Boar Spear takes it up, faces the charge and meets it")
	clear.call()
	isle.tree_spots = spots
	bot.queue_free()
	await frames(2)


## Venadora: comes at her hour near the quarry; volley, antler charge (stopped by a trunk), snare, the Horn
## Call (broken by damage, or revealing everyone and sending the herd), Into the Green and the pounce; at a
## third of her health she flees for the Heart Oak, caught on the way or healing there once; dawn waits
## for her.
func _venadora(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["venadora"]
	check(def.get("god_boss", false) and Icons.exists("venadora") and def["maps"] == ["selvaria"] and Game.zombie_pool_plan().get("venadora", 0) == 1
		and Director.BOSS_CARDS.has(VenaMind.ID) and not ZombieDefs.roams("venadora", 9000.0, "selvaria"), "Venadora is Selvaria's god, with her icon and her card")
	check(Sfx.NAMES.has("boss_bells_venadora") and Net.SOUNDS.find("boss_bells_venadora") == Net.SOUNDS.find("venadora_heal") + 1 and Net.SOUNDS.find("venadora_voice") == Net.SOUNDS.find("master_arrives") + 1 and ["venadora_voice", "venadora_hurt", "venadora_death", "venadora_draw", "venadora_arrows", "venadora_snort", "venadora_charge", "venadora_tree", "venadora_snare", "venadora_roots", "venadora_call_rise", "venadora_call", "venadora_sink", "venadora_pounce", "venadora_strike", "venadora_flee", "venadora_heal"].all(func(n: String) -> bool: return Sfx.NAMES.has(n) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % n)),
		"her bells and voice and every move are heard, added at the end of the sounds")
	check(isle.heart_oak_at != Vector3.INF and Vector2(isle.heart_oak_at.x, isle.heart_oak_at.z).length() < 10.0, "the map knows where the Heart Oak stands")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	var dir := isle.director
	var you := isle.player
	you.dead = false
	you.guard_left = 0.0
	you.velocity = Vector3.ZERO
	you.hunted_left = 0.0
	dir._mist_boss_spawned = false
	dir._mist_boss_defeated = false
	dir.elapsed = VenaMind.ARRIVAL - 5.0
	dir._tick_mist_boss()
	check(not isle.zombies.any(func(z: Zombie) -> bool: return z.type_id == "venadora"), "she is not out before her hour")
	check(dir.requires_regent(), "and dawn will wait for her")
	dir.elapsed = VenaMind.ARRIVAL + 1.0
	dir._tick_mist_boss()
	dir._tick_mist_boss()
	var them := isle.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "venadora" and z.is_alive())
	check(them.size() == 1 and dir.boss_card == VenaMind.ID, "at her hour she comes, once, with her card")
	if them.is_empty():
		return
	var v: Zombie = them[0]
	var nearest := 9999.0
	for p: Target in isle.players:
		nearest = minf(nearest, p.global_position.distance_to(v.position))
	check(nearest >= Director.MASTER_FROM - 1.0, "out of the forest, not at anyone's elbow (%.0f m)" % nearest)
	var mind := v.mesenlla_mind as VenaMind
	mind.phase = ""
	mind._risen = true
	v.mesenlla_warning = false
	var at := Vector3(0, 0, 20)
	at.y = isle.ground_at(at)
	v.position = at
	you.global_position = at + Vector3(0, 0, 12)
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	# Volley.
	mind._volley(v)
	var arrows := isle.mist_seals.filter(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.VOLLEY)
	check(arrows.size() == VenaMind.VOLLEY_PER and v.is_warning() and v._current_anim == "m_cast" and arrows.any(func(s: MistSeal) -> bool: return s.contains(you.global_position)),
		"her volley falls in rings round you, one on you")
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	mind._done(v)
	# The Antler Charge: past you on open ground; into a trunk if one stands in her line.
	var spots := isle.tree_spots.duplicate()
	isle.tree_spots.clear()
	mind._lower(v, you)
	var line := isle.mist_seals.filter(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.CHARGE)
	check(line.size() >= 5 and not mind._charge_tree and mind._charge_to.distance_to(v.position) > you.global_position.distance_to(v.position) and line.any(func(s: MistSeal) -> bool: return s.contains(you.global_position)),
		"her charge is marked, a line from her past you")
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	mind._done(v)
	isle.tree_spots.append(at + Vector3(0.3, 0, 7.0))
	mind._lower(v, you)
	check(mind._charge_tree and absf(mind._charge_to.z - (at.z + 7.0)) < 0.6, "with a trunk in her line, the line ends at the tree")
	for k in int((VenaMind.ANTLER_TELL + 1.5) / 0.05):
		mind.tick(v, you, you.global_position - v.position, 12.0, 0.05)
		if mind.phase == "stunned":
			break
	check(mind.phase == "stunned" and v._current_anim == "m_stag", "she runs into it, and is stunned")
	isle.tree_spots.assign(spots)
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	mind._done(v)
	v.position = at
	# A charge ring throws you aside.
	MistSeal.cast(v, you.global_position, VenaMind.ANTLER_WIDTH, 0.5, 10.0, 0.0, MistSeal.Style.CHARGE, 0.0)
	you.velocity = Vector3.ZERO
	(isle.mist_seals.back() as MistSeal).strike()
	check(absf(you.velocity.x) > VenaMind.ANTLER_KNOCK * 0.5, "whoever she runs down is thrown aside")
	you.velocity = Vector3.ZERO
	# Snare Ring.
	isle.selva_hunt.quarry = isle.peer_of(you)
	mind._snare(v)
	var snare: MistSeal = isle.mist_seals.back()
	check(snare.style == MistSeal.Style.SNARE and snare.contains(you.global_position), "her ring of roots is marked under the quarry")
	you._status_immune = 0.0
	snare.strike()
	check(you.rooted_left > 0.0, "and roots whoever is still in it")
	you.rooted_left = 0.0
	mind._done(v)
	# The Horn Call: broken by damage, or blown.
	mind._call(v)
	check(mind.phase == "call" and v.is_warning() and v._current_anim == "m_howl", "she raises her horn")
	v.take_damage(VenaMind.call_break(isle) * 0.3, Vector3.ZERO, 0.0, v.centre())
	check(mind.phase == "call", "a little damage does not break the call")
	v.take_damage(VenaMind.call_break(isle), Vector3.ZERO, 0.0, v.centre())
	check(mind.phase != "call" and dir.banner.contains("You stopped"), "enough breaks it, and whoever did is told")
	mind._done(v)
	mind._call(v)
	var herds := isle.stampedes.size()
	for k in int(VenaMind.CALL_TELL / 0.1) + 2:
		mind.tick(v, you, you.global_position - v.position, 12.0, 0.1)
	check(you.hunted_left > 0.0 and you.is_lit() and isle.stampedes.size() > herds, "blown, the hunt sees every one of you, and the herd is sent")
	var th: Vector3 = isle.thickets[0]
	var was := you.global_position
	you.global_position = Vector3(th.x, isle.ground_at(Vector3(th.x, 0, th.y)), th.y)
	you.cover_broken_left = 0.0
	isle.selva_hunt._tick_player(you, 0.05)
	check(you.hidden_left == 0.0, "no thicket hides you from it")
	you.global_position = was
	you.hunted_left = 0.0
	for st: SelvaStampede in isle.stampedes.duplicate():
		st.queue_free()
	await get_tree().process_frame
	mind._done(v)
	# Into the Green, driven out by light.
	mind._sink(v)
	check(mind.phase == "green" and v._current_anim == "m_sink", "she sinks into the green")
	v.reveal(2.0)
	mind.tick(v, you, you.global_position - v.position, 12.0, 0.05)
	var pounce: MistSeal = isle.mist_seals.back()
	check(mind.phase == "pounce" and v._current_anim == "m_lunge" and pounce.style == MistSeal.Style.POUNCE and pounce.contains(you.global_position), "light drives her out, in a pounce on the quarry, marked first")
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	mind._done(v)
	v.revealed_left = 0.0
	# Her flight: at a third of her health she runs for the Heart Oak.
	v.hp = v.max_hp * VenaMind.FLEE_AT - 1.0
	mind.tick(v, you, you.global_position - v.position, 12.0, 0.05)
	check(mind.phase == "flee" and v._current_anim == "m_beast" and dir.banner.contains("Heart Oak"), "at a third of her health she flees for the Heart Oak")
	var start := Vector2(v.position.x - isle.heart_oak_at.x, v.position.z - isle.heart_oak_at.z).length()
	for k in 60:
		v._physics_process(1.0 / 30.0)
	var now := Vector2(v.position.x - isle.heart_oak_at.x, v.position.z - isle.heart_oak_at.z).length()
	check(now < start - 4.0, "she runs for it (%.0f m to go from %.0f)" % [now, start])
	# From far off (the Ruined Tower), round the forest, all the way.
	var tower: Vector3 = isle.selva_hunt.lodge(1)["at"]
	v.position = Vector3(tower.x, isle.ground_at(tower), tower.z)
	mind._flee(v)
	var ran := 0.0
	while ran < 40.0 and mind.phase == "flee":
		v._physics_process(1.0 / 30.0)
		ran += 1.0 / 30.0
	check(mind.phase == "rise" and Vector2(v.position.x - isle.heart_oak_at.x, v.position.z - isle.heart_oak_at.z).length() <= VenaMind.OAK_REACH + 0.5,
		"from the Ruined Tower she reaches the Heart Oak, round the forest (%.1f s)" % ran)
	mind._fled = true
	mind._healed = false
	mind.phase = "flee"
	_hp_reset(v, mind)
	# Caught on the way.
	v.take_damage(v.max_hp * VenaMind.CATCH + 1.0, Vector3.ZERO, 0.0, v.centre())
	check(mind.phase == "stunned" and dir.banner.contains("Caught"), "damage enough on the way catches her: she turns at bay, stunned")
	# Or, reaching the oak, she heals there, once.
	mind._fled = false
	mind._healed = false
	mind._done(v)
	v.hp = v.max_hp * VenaMind.FLEE_AT - 1.0
	mind.tick(v, you, you.global_position - v.position, 12.0, 0.05)
	v.position = isle.heart_oak_at + Vector3(0, 0, VenaMind.OAK_REACH - 1.0)
	var hp := v.hp
	mind.tick(v, you, you.global_position - v.position, 12.0, 0.05)
	check(v.hp > hp + v.max_hp * VenaMind.HEAL * 0.9 and mind._stage == 2 and v._current_anim == "m_rise", "reaching the oak, she heals there")
	mind._done(v)
	mind.tick(v, you, you.global_position - v.position, 12.0, 0.05)
	check(mind.phase != "flee", "and flees only once")
	# Killed, dawn may come.
	v.take_damage(v.hp + 1.0, Vector3.ZERO, 0.0, v.centre())
	check(not v.is_alive() and dir._mist_boss_defeated, "killed, dawn may come")
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	dir._mist_boss_spawned = false
	dir._mist_boss_defeated = false
	dir.elapsed = 0.0
	isle.selva_hunt.quarry = 0


## The Trophy Thralls (DEC-024): Selvaria's common roamers, in bands; one that sees you from a distance
## bugles, and the others within reach run to where it saw you; a blow in its tell chokes the call; a
## fallen Thrall's trophy falls from its head and lies on the ground.
func _trophy_thralls(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["trophy_thrall"]
	check(Icons.exists("trophy_thrall") and def["maps"] == ["selvaria"] and ZombieDefs.roams("trophy_thrall", 0.0, "selvaria") and Game.zombie_pool_plan().get("trophy_thrall", 0) >= 12
		and not ZombieDefs.roams("trophy_thrall", 600.0, "fontanova"), "Trophy Thralls roam Selvaria from the start, and nowhere else")
	var picks := {}
	for k in 400:
		var id := ZombieDefs.pick_roamer(10.0, "selvaria")
		picks[id] = int(picks.get(id, 0)) + 1
	check(picks.keys() == ["trophy_thrall"], "at the start they are all that roam (%s)" % str(picks))
	check(Net.ANIMS.has("Bugle") and BodyAnim.POSES.has("Bugle") and Net.ANIMS.size() <= 63, "its bugle is a pose every phone is sent")
	check(["thrall_inhale", "thrall_bugle", "thrall_voice", "thrall_hurt", "thrall_death"].all(func(n: String) -> bool: return Sfx.NAMES.has(n) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % n))
		and Net.SOUNDS.find("thrall_inhale") == Net.SOUNDS.find("boss_bells_venadora") + 1, "its breath, bugle and voice are heard, added after the older sounds")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	var you := isle.player
	you.dead = false
	var at := Vector3(0, 0, 20)
	at.y = isle.ground_at(at)
	you.global_position = at + Vector3(0, 0, 14)
	# A band.
	isle.spawn_zombie("trophy_thrall", at)
	var a: Zombie = isle.zombies.back()
	isle.director._thrall_band(a)
	var band := isle.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "trophy_thrall" and z.is_alive())
	check(band.size() >= SelvaWildMind.BAND.x and band.size() <= SelvaWildMind.BAND.y and band.all(func(z: Zombie) -> bool: return z.position.distance_to(a.position) <= SelvaWildMind.BAND_SPREAD + 0.1),
		"they come in a band of %d" % band.size())
	for z: Zombie in band:
		if z != a:
			z.release()
	# One within reach of its call, one beyond it.
	var near_at := at + Vector3(-25, 0, -10)
	near_at.y = isle.ground_at(near_at)
	isle.spawn_zombie("trophy_thrall", near_at)
	var b: Zombie = isle.zombies.back()
	var far_at := at + Vector3(0, 0, -(SelvaWildMind.BUGLE_REACH + 10.0))
	far_at.y = isle.ground_at(far_at)
	isle.spawn_zombie("trophy_thrall", far_at)
	var c: Zombie = isle.zombies.back()
	for z: Zombie in [b, c]:
		z.state = Zombie.State.ROAM
		z._clear_goal()
	var ma := a.mesenlla_mind as SelvaWildMind
	var mb := b.mesenlla_mind as SelvaWildMind
	ma.cooldown = 0.0
	mb.cooldown = 0.0
	# Too close, it just fights.
	you.global_position = at + Vector3(0, 0, SelvaWildMind.BUGLE_NEAR - 2.0)
	a._sees = true
	check(not ma.tick(a, you, you.global_position - a.position, SelvaWildMind.BUGLE_NEAR - 2.0, 0.05) and ma.phase == "", "close in, it fights instead of calling")
	# Seen from a distance: it calls.
	you.global_position = at + Vector3(0, 0, 14)
	check(ma.tick(a, you, you.global_position - a.position, 14.0, 0.05) and ma.phase == "bugle" and a._current_anim == "Bugle", "seeing you from a distance, it throws its head back to bugle")
	b._sees = true
	check(not mb.tick(b, you, you.global_position - b.position, 30.0, 0.05) or mb.phase != "bugle", "another nearby does not call over it")
	var seen := you.global_position
	you.global_position = at + Vector3(10, 0, 30) # (gone from there by the time it calls)
	for k in int(SelvaWildMind.BUGLE_TELL / 0.05) + 2:
		ma.tick(a, you, you.global_position - a.position, 14.0, 0.05)
	check(ma.phase == "" and b.state == Zombie.State.CHASE and b._last_seen.distance_to(seen) < 0.5, "its bugle sends the others within reach running to where it saw you")
	check(c.state != Zombie.State.CHASE, "one beyond its reach does not hear it")
	check(SelvaWildMind.hushed(b), "and the others hold their calls a while")
	# A blow in its tell chokes the call.
	b.state = Zombie.State.ROAM
	b._clear_goal()
	ma._bugled_at = -99.0
	mb._bugled_at = -99.0
	ma.cooldown = 0.0
	you.global_position = seen
	ma.tick(a, you, you.global_position - a.position, 14.0, 0.05)
	a.take_damage(5.0, Vector3.ZERO, 0.0, a.centre())
	for k in int(SelvaWildMind.BUGLE_TELL / 0.05) + 2:
		ma.tick(a, you, you.global_position - a.position, 14.0, 0.05)
	check(ma.phase == "" and b.state != Zombie.State.CHASE and ma.cooldown > 1.0, "a blow in its tell chokes the call, and nobody comes")
	# Killed: its trophy falls from its head and lies on the ground.
	var pieces := isle.get_children().size()
	a.take_damage(a.hp + 1.0, Vector3.ZERO, 0.0, a.centre())
	var trophy: MeshInstance3D = null
	for n: Node in isle.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh == SelvaGear._meshes.get("thrall_trophy"):
			trophy = n
	check(trophy != null and isle.get_children().size() > pieces, "killed, its trophy falls from its head")
	await get_tree().create_timer(1.0).timeout
	if trophy:
		var middle := trophy.global_transform * SelvaGear.TROPHY_MIDDLE
		check(absf(middle.y - isle.ground_at(middle)) < 0.4 and (trophy.global_basis * Vector3.BACK).normalized().y > 0.8, "and comes to rest on its back on the ground, the skull looking up")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame


## The Bristle Sow and her Tusklings (DEC-024): a family; the litter tears thickets up so they hide nobody
## for a while; the sow warns off whoever comes near and charges whoever stays, or hurts one of hers.
func _bristle_sow(isle: World) -> void:
	for id: String in ["bristle_sow", "tuskling"]:
		var def: Dictionary = ZombieDefs.ALL[id]
		check(Icons.exists(id) and def["maps"] == ["selvaria"] and Game.zombie_pool_plan().get(id, 0) > 0 and MesenllaModels.KINDS.has(id), "%s: Selvaria's, with its own rig and icon" % id)
	check(ZombieDefs.roams("bristle_sow", 61.0, "selvaria") and not ZombieDefs.roams("bristle_sow", 30.0, "selvaria") and not ZombieDefs.roams("tuskling", 9000.0, "selvaria"),
		"sows roam from the first minute; piglets only ever come with their mother")
	check(["sow_grunt", "sow_warn", "sow_charge", "sow_gore", "sow_tree", "sow_hurt", "sow_death", "tuskling_squeak", "tuskling_root", "tuskling_nip", "tuskling_hurt", "tuskling_death", "thicket_torn"].all(func(n: String) -> bool: return Sfx.NAMES.has(n) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % n))
		and Net.SOUNDS.find("sow_grunt") == Net.SOUNDS.find("thrall_death") + 1, "their grunts, squeals and the thicket tearing are heard, added after the older sounds")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	var hunt := isle.selva_hunt
	var you := isle.player
	you.dead = false
	you.guard_left = 0.0
	# A family, by a thicket.
	var ti := 0
	var t: Vector3 = isle.thickets[ti]
	var tat := Vector3(t.x, isle.ground_at(Vector3(t.x, 0, t.y)), t.y)
	var at := tat + Vector3(t.z + 4.0, 0, 0)
	at.y = isle.ground_at(at)
	you.global_position = at + Vector3(0, 0, 40)
	isle.spawn_zombie("bristle_sow", at)
	var sow: Zombie = isle.zombies.back()
	isle.director._sow_family(sow)
	var sm := sow.mesenlla_mind as SelvaWildMind
	check(sm.litter.size() >= SelvaWildMind.LITTER.x and sm.litter.size() <= SelvaWildMind.LITTER.y and sm.litter.all(func(p: Zombie) -> bool: return (p.mesenlla_mind as SelvaWildMind).mother == sow),
		"she comes with a litter of %d at her heels" % sm.litter.size())
	isle.spawn_zombie("bristle_sow", at + Vector3(30, 0, 0))
	var picks := {}
	for k in 300:
		isle.director.elapsed = 400.0
		picks[isle.director._pick_roamer()] = true
	check(not picks.has("bristle_sow") and not picks.has("tuskling"), "no more than %d families are out at once" % SelvaWildMind.SOW_MOST)
	(isle.zombies.back() as Zombie).release()
	# A piglet roots up the thicket: it hides nobody until it grows back.
	var pig: Zombie = sm.litter[0]
	var pm := pig.mesenlla_mind as SelvaWildMind
	pm.cooldown_b = 0.0
	pm.tick(pig, you, Vector3.ZERO, 40.0, 0.05)
	check(pm.phase == "to_root" and pm._rooting >= 0, "a piglet makes for a thicket near its mother")
	var going := pm._rooting
	var step := _frame_step(pig)
	for k in int(20.0 / step):
		pig._physics_process(step)
		if pm.phase != "to_root":
			break
	check(pm.phase == "root" and pig._current_anim == "m_boar", "and roots in it")
	for k in int(SelvaWildMind.ROOT_TIME / 0.1) + 2:
		pm.tick(pig, you, Vector3.ZERO, 40.0, 0.1)
	check(hunt.is_torn(going) and pm.phase == "follow", "until it is torn up")
	var g: Vector3 = isle.thickets[going]
	var inside := Vector3(g.x, isle.ground_at(Vector3(g.x, 0, g.y)), g.y)
	check(not hunt.in_thicket(inside), "a torn thicket hides nobody")
	var was := you.global_position
	you.global_position = inside
	you.cover_broken_left = 0.0
	hunt._tick_player(you, 0.05)
	check(you.hidden_left == 0.0, "standing in it, you are not hidden")
	hunt._grow_back(0.1)
	var flat: Array = FontaFlora.herb_material().get_shader_parameter("flattened")
	check(flat.size() == SelvaHunt.TORN_MOST and (flat[0] as Vector4).w > 0.0 and absf((flat[0] as Vector4).x - g.x) < 0.01, "its plants are drawn flattened")
	hunt._grow_back(SelvaWildMind.TORN_TIME)
	hunt._grow_back(0.1)
	hunt._tick_player(you, 0.05)
	check(not hunt.is_torn(going) and hunt.in_thicket(inside) and you.hidden_left > 0.0, "once it grows back, it hides you again")
	flat = FontaFlora.herb_material().get_shader_parameter("flattened")
	check((flat[0] as Vector4).w == 0.0, "and its plants stand back up")
	you.global_position = was
	# A cornered piglet nips.
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	pm.phase = "follow"
	pm.cooldown = 0.0
	pm.cooldown_b = 99.0
	you.global_position = pig.position + Vector3(0.8, 0, 0)
	pm.tick(pig, you, Vector3.ZERO, 0.8, 0.05)
	check(pm.phase == "nip" and isle.mist_seals.any(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.NIP and s.contains(you.global_position)), "corner one and it nips at your ankles")
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	pm.phase = "follow"
	# The sow warns off whoever comes near; walk away and she lets it be.
	for p: Zombie in sm.litter:
		p.position = sow.position + Vector3(0, 0, -2)
		(p.mesenlla_mind as SelvaWildMind).cooldown_b = 99.0
	sm.phase = "graze"
	sm.cooldown = 0.0
	sm.rage_left = 0.0
	you.global_position = sow.position + Vector3(0, 0, SelvaWildMind.SOW_WARN - 1.0)
	sm.tick(sow, you, Vector3.ZERO, 6.0, 0.05)
	check(sm.phase == "warn" and sow._current_anim == "m_paw" and not sow.is_warning(), "come near her family and she bristles and paws the ground, warning you off")
	you.global_position = sow.position + Vector3(0, 0, SelvaWildMind.SOW_WARN + 6.0)
	for k in int(SelvaWildMind.SOW_WARN_TIME / 0.1) + 2:
		sm.tick(sow, you, Vector3.ZERO, 13.0, 0.1)
	check(sm.phase == "graze" and not isle.mist_seals.any(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.TUSK), "back away and she lets you be")
	# Stay, and she charges: a marked line through you.
	sm.cooldown = 0.0
	you.global_position = sow.position + Vector3(0, 0, SelvaWildMind.SOW_CLOSE - 2.0)
	sm.tick(sow, you, Vector3.ZERO, 3.0, 0.05)
	for k in int(SelvaWildMind.SOW_WARN_TIME / 0.1) + 2:
		sm.tick(sow, you, Vector3.ZERO, 3.0, 0.1)
		if sm.phase == "lower":
			break
	check(sm.phase == "lower" and sm.rage_at == you and sow.is_warning() and isle.mist_seals.any(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.TUSK and s.contains(you.global_position)),
		"stay close and she lowers her head to charge: her line is marked through you")
	var line := (isle.mist_seals.filter(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.TUSK and s.contains(you.global_position)) as Array).front() as MistSeal
	you.velocity = Vector3.ZERO
	you._status_immune = 0.0
	line.strike()
	check(you.velocity.length() > SelvaWildMind.SOW_TOSS * 0.6 and you.velocity.y > 2.0, "whoever is in it is tossed")
	var hp := you.hp
	you.velocity = Vector3.ZERO
	var next_ring := (isle.mist_seals.filter(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.TUSK and s != line) as Array)
	if not next_ring.is_empty():
		(next_ring[0] as MistSeal).position = you.global_position
		(next_ring[0] as MistSeal).strike()
	check(you.velocity == Vector3.ZERO and you.hp == hp, "her charge hits you once, however many of its rings you are carried through")
	you.velocity = Vector3.ZERO
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	for k in 60:
		sm.tick(sow, you, Vector3.ZERO, 3.0, 0.05)
		if sm.phase in ["after", "rage", "graze"]:
			break
	check(sm.phase in ["after", "rage"] and sow.position.distance_to(at) > 2.0, "and she runs her line")
	# A trunk in her line: she runs into it, dazed.
	sow.position = at
	var spots := isle.tree_spots.duplicate()
	isle.tree_spots.clear()
	isle.tree_spots.append(at + Vector3(0.2, 0, 4.0))
	you.global_position = at + Vector3(0, 0, 8.0)
	sm.cooldown = 0.0
	sm._lower(sow, you)
	check(sm._charge_tree and sm._charge_to.distance_to(at) < 4.6, "a trunk in her line ends it")
	for k in 120:
		sm.tick(sow, you, Vector3.ZERO, 8.0, 0.05)
		if sm.phase == "dazed":
			break
	check(sm.phase == "dazed" and sow._current_anim == "m_stag", "she runs into the tree, and is dazed")
	isle.tree_spots.assign(spots)
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	# Hurt one of hers and she turns on you; kill the whole litter and she does not stop.
	sm.phase = "graze"
	sm.rage_at = null
	sm.rage_left = 0.0
	sow.position = at
	you.global_position = at + Vector3(0, 0, 30.0)
	var first: Zombie = sm.litter[0]
	first.take_damage(2.0, Vector3.ZERO, 0.0, first.centre())
	check(sm.rage_at == you and sm.phase == "rage" and sm.rage_left > 0.0 and sm.rage_left < INF, "hurt one of her litter, even from afar, and she comes for you")
	for p: Zombie in sm.litter.duplicate():
		p.take_damage(p.hp + 1.0, Vector3.ZERO, 0.0, p.centre())
	check(sm.litter.is_empty() and sm.rage_left == INF, "kill her whole litter and she will not stop")
	sow.take_damage(sow.hp + 1.0, Vector3.ZERO, 0.0, sow.centre())
	check(not sow.is_alive(), "she can be killed")
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	hunt.torn.clear()
	hunt._grow_back(0.1)
	await get_tree().process_frame


## The Bloodtick (DEC-024): on the trunks; it drops onto whoever passes under, drinks, and the dead follow
## its scent; a friend's blow or the lodge's fire gets it off; gorged, it lets go and crawls after you.
func _bloodtick(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["bloodtick"]
	check(Icons.exists("bloodtick") and def["maps"] == ["selvaria"] and Game.zombie_pool_plan().get("bloodtick", 0) >= SelvaWildMind.TICK_SITES and MesenllaModels.KINDS.has("bloodtick")
		and not ZombieDefs.roams("bloodtick", 9000.0, "selvaria"), "Bloodticks are Selvaria's, on a rig of their own, set on the trees rather than roaming")
	check(["tick_quest", "tick_drop", "tick_latch", "tick_burn", "tick_hurt", "tick_death"].all(func(n: String) -> bool: return Sfx.NAMES.has(n) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % n))
		and Net.SOUNDS.find("tick_quest") == Net.SOUNDS.find("thicket_torn") + 1, "its sounds are heard, added after the older ones")
	check(StatusCatalog.TIMED.any(func(e: Dictionary) -> bool: return e["field"] == "ticked_left"), "a tick on you shows on the status bar")
	check(isle.tree_girth.size() == isle.tree_spots.size() and isle.tree_girth.any(func(g: float) -> bool: return g > 0.1 and g < 0.8), "every tree's girth is known")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	var dir := isle.director
	var hunt := isle.selva_hunt
	var you := isle.player
	you.dead = false
	you.guard_left = 0.0
	you.hp = you.max_hp()
	dir._tick_sites.clear()
	dir._ticks.clear()
	dir.elapsed = 0.0
	dir.set_ticks()
	var ticks := isle.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "bloodtick" and z.is_alive())
	check(ticks.size() == SelvaWildMind.TICK_SITES, "the night begins with %d ticks on the trees" % ticks.size())
	var placed := true
	for t: Zombie in ticks:
		var m := t.mesenlla_mind as SelvaWildMind
		var site: Vector4 = dir._tick_sites[t.get_meta("tick_site")]
		var off := Vector2(t.position.x - site.x, t.position.z - site.z).length()
		placed = placed and m.phase == "perched" and t._current_anim == "m_rise" and absf(off - site.w) < 0.1 and absf(t.position.y - isle.ground_at(Vector3(site.x, 0, site.z)) - SelvaWildMind.TICK_HIGH) < 0.05
		placed = placed and not isle.sanctuary_spots.any(func(s: Dictionary) -> bool: return Vector2(s["at"].x - site.x, s["at"].z - site.z).length() < 20.0)
	check(placed, "each clings to the bark of its trunk, head-high and more, away from the lodges")
	var tick: Zombie = ticks[0]
	var tm := tick.mesenlla_mind as SelvaWildMind
	var under := Vector3(tm.perch.x, isle.ground_at(tm.perch), tm.perch.z)
	for o: Zombie in ticks:
		if o != tick:
			o.release()
	# Questing, then dropping onto whoever passes under it.
	you.global_position = under + Vector3(4.0, 0, 0)
	tm.tick(tick, you, Vector3.ZERO, 4.0, 0.05)
	check(tm.phase == "quest" and tick._current_anim == "m_paw" and tick.position == tm.perch, "come near and it reaches out from its trunk")
	you.global_position = under + Vector3(0.6, 0, 0)
	tm.tick(tick, you, Vector3.ZERO, 0.6, 0.05)
	check(tm.phase == "drop" and tick._current_anim == "m_dive", "pass under and it drops")
	for k in int(SelvaWildMind.DROP_TIME / 0.05) + 2:
		tm.tick(tick, you, Vector3.ZERO, 0.6, 0.05)
	check(tm.phase == "latched" and you.tick_on == tick.net_id and you.ticked_left > 0.0 and tick.collision_layer == 0 and tick._current_anim == "m_bite", "onto your back")
	check(you.is_lit(), "the dead can smell you out")
	# It drinks.
	var hp := you.hp
	you._status_immune = 0.0
	for k in 21:
		you._tick_drinks(0.1)
	check(you.hp < hp - SelvaWildMind.DRAIN, "it drinks (%.1f)" % (hp - you.hp)) # (armour takes its share)
	you.hp = you.max_hp()
	# The dead follow the scent.
	var far := you.global_position + Vector3(20, 0, 0)
	far.y = isle.ground_at(far)
	isle.spawn_zombie("trophy_thrall", far)
	var t2: Zombie = isle.zombies.back()
	t2.state = Zombie.State.ROAM
	tm._scent = 0.0
	tm.tick(tick, you, Vector3.ZERO, 0.0, 0.05)
	check(t2.state == Zombie.State.CHASE and t2._last_seen.distance_to(you.global_position) < 0.5, "the dead within reach come to where you are")
	t2.release()
	# No thicket hides you.
	var th: Vector3 = isle.thickets[1]
	var was := you.global_position
	you.global_position = Vector3(th.x, isle.ground_at(Vector3(th.x, 0, th.y)), th.y)
	you.cover_broken_left = 0.0
	hunt.torn.clear()
	hunt._tick_player(you, 0.05)
	check(you.hidden_left == 0.0, "with a tick on you, no thicket hides you")
	you.global_position = was
	# A friend's blow kills it.
	tick.take_damage(tick.hp + 1.0, Vector3.ZERO, 0.0, tick.position)
	you._tick_drinks(0.05)
	check(not tick.is_alive() and you.tick_on == 0 and you.ticked_left == 0.0, "a blow kills it, and it is gone from your back")
	# The lodge's fire burns one off.
	var lodge := hunt.lit_lodge()
	if not lodge.is_empty():
		isle.spawn_zombie("bloodtick", you.global_position)
		var t3: Zombie = isle.zombies.back()
		var m3 := t3.mesenlla_mind as SelvaWildMind
		m3._latch(t3, you)
		check(you.tick_on == t3.net_id, "another climbs on")
		you.global_position = lodge["at"] + Vector3(1.0, 0, 0)
		isle.selva_hunt.kindle = 1.0 # (once its fire has caught)
		m3.tick(t3, you, Vector3.ZERO, 0.0, 0.05)
		you._tick_drinks(0.05)
		check(not t3.is_alive() and you.tick_on == 0, "the lit lodge's fire burns it off")
		you.global_position = was
	# Gorged, one lets go, then crawls after you and climbs back on.
	isle.spawn_zombie("bloodtick", you.global_position)
	var t4: Zombie = isle.zombies.back()
	var m4 := t4.mesenlla_mind as SelvaWildMind
	m4._latch(t4, you)
	m4._drank = SelvaWildMind.GORGED_AFTER
	m4.tick(t4, you, Vector3.ZERO, 0.0, 0.05)
	check(m4.phase == "ground" and you.tick_on == 0 and t4.collision_layer == Zombie.LAYER, "gorged, it lets go")
	you.global_position = t4.position + Vector3(SelvaWildMind.LATCH_REACH * 0.5, 0, 0)
	m4.tick(t4, you, Vector3.ZERO, 0.5, 0.05)
	check(m4.phase == "climb" and t4._current_anim == "m_lunge", "on the ground, it goes for you again")
	for k in int(SelvaWildMind.CLIMB_TELL / 0.05) + 2:
		m4.tick(t4, you, Vector3.ZERO, 0.5, 0.05)
	check(m4.phase == "latched" and you.tick_on == t4.net_id, "and climbs back on")
	you.latch_tick(0)
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	dir._tick_sites.clear()
	dir._ticks.clear()
	await get_tree().process_frame


## The Trophy Hall (DEC-025): fallen Thralls leave trophies to carry; three hung on the gate open it;
## Venadora's Recurve (its arrows mark the quarry) and the Mantle of Leaves (stand still, hidden) lie inside.
func _trophy_hall(isle: World) -> void:
	var hall := isle.selva_hall
	check(hall != null and hall.hung == 0 and not hall.open, "Selvaria has its Trophy Hall, its gate shut")
	if hall == null:
		return
	isle.director.set_process(false) # (the night's own Thralls, and its herds, keep out of it: LL-036)
	for st: SelvaStampede in isle.stampedes.duplicate():
		st.queue_free()
	isle.stampedes.clear()
	check(["trophy_take", "trophy_hang", "hall_open", "recurve_shot", "quarry_mark", "mantle_hide"].all(func(n: String) -> bool: return Sfx.NAMES.has(n) and Net.SOUNDS.has(n) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % n))
		and Net.SOUNDS.find("trophy_take") > Net.SOUNDS.find("turned_hunt"), "its sounds are heard, added after the older ones")
	check(["thrall_trophy", "venadora_recurve", "mantle_of_leaves"].all(func(n: String) -> bool: return Icons.exists(n)) and Icons.weapon(WeaponDefs.RECURVE) == "venadora_recurve", "the trophy, the bow and the mantle have their icons")
	var gate := hall.gate_at.origin
	check(absf(gate.x + 26.0) < 0.5 and absf(gate.z + 97.5) < 0.5 and not isle.grid.is_free(isle.grid.to_cell(gate)), "its gate stands in the gap in the Hall's wall, and nothing walks through it")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	var you := isle.player
	you.dead = false
	you.hp = you.max_hp()
	you.trophies = 0
	for k: Variant in isle.pickups.duplicate():
		if is_instance_valid(k) and (k as Pickup).kind == Pickup.Kind.TROPHY:
			isle.remove_pickup(k) # (the Thralls' earlier)
	# A fallen Thrall leaves a trophy to take up.
	var at := Vector3(-26, 0, -80)
	at.y = isle.ground_at(at)
	hall.trophy_tally = 0.0
	var none := 0
	for k in 2: # (a share of them, steadily)
		isle.spawn_zombie("trophy_thrall", at)
		var t0: Zombie = isle.zombies.back()
		t0.set_physics_process(false)
		t0.take_damage(t0.hp + 1.0, Vector3.ZERO, 0.0, t0.centre())
	await get_tree().create_timer(SelvaGear.TROPHY_RISE + 0.3).timeout
	none = isle.pickups.filter(func(k: Pickup) -> bool: return is_instance_valid(k) and k.kind == Pickup.Kind.TROPHY).size()
	check(none == 0 and SelvaHall.TROPHY_SHARE < 0.5 and SelvaHall.PEGS > SelvaHall.TROPHY_MAX * 2, "not every Thrall leaves a trophy, and the Hall wants many")
	hall.trophy_tally = 0.95
	isle.spawn_zombie("trophy_thrall", at)
	var thrall: Zombie = isle.zombies.back()
	thrall.set_physics_process(false)
	thrall.take_damage(thrall.hp + 1.0, Vector3.ZERO, 0.0, thrall.centre())
	await get_tree().create_timer(SelvaGear.TROPHY_RISE + 0.3).timeout
	var left := isle.pickups.filter(func(k: Pickup) -> bool: return is_instance_valid(k) and k.kind == Pickup.Kind.TROPHY and k.global_position.distance_to(at) < 6.0)
	check(left.size() == 1 and (left[0] as Pickup).global_position.distance_to(at) < 2.5 and (left[0] as Pickup).life > 100.0, "a fallen Thrall leaves its trophy to take up")
	if left.is_empty():
		return
	var trophy: Pickup = left[0]
	check(trophy.display_name() == "Thrall Trophy" and trophy.effect_description(you).contains("Trophy Hall"), "it says what it is for")
	you.global_position = trophy.global_position
	isle._scan_pickups_for(you)
	check(you.trophies == 1 and not is_instance_valid(trophy) or trophy.is_queued_for_deletion(), "walked over, it is carried")
	check(you.status_effects().any(func(e: Dictionary) -> bool: return e["icon"] == "thrall_trophy" and int(e["stacks"]) == 1), "and shows on the status bar")
	# No more than three are carried.
	you.trophies = SelvaHall.TROPHY_MAX
	var extra := isle.spawn_pickup_at(you.global_position, Pickup.Kind.TROPHY, "trophy")
	isle._scan_pickups_for(you)
	check(you.trophies == SelvaHall.TROPHY_MAX and is_instance_valid(extra) and not extra.is_queued_for_deletion(), "no more than %d are carried" % SelvaHall.TROPHY_MAX)
	isle.remove_pickup(extra)
	# Fallen, you leave them where you fell.
	var stood := you.global_position
	you._kill()
	var dropped := isle.pickups.filter(func(k: Pickup) -> bool: return is_instance_valid(k) and not k.is_queued_for_deletion() and k.kind == Pickup.Kind.TROPHY and k.global_position.distance_to(stood) < 2.0)
	check(you.trophies == 0 and dropped.size() == SelvaHall.TROPHY_MAX, "fallen, you leave them where you fell")
	you.respawn(stood)
	you.guard_left = 0.0
	you.dead = false
	you.hp = you.max_hp()
	for k: Pickup in dropped:
		isle.remove_pickup(k)
	# Hung on the gate, one by one; the third opens it.
	you.trophies = 2
	you.global_position = hall.hang_spot()
	hall._physics_process(SelvaHall.HANG_EVERY + 0.05)
	hall._physics_process(SelvaHall.HANG_EVERY + 0.05)
	check(hall.hung == 2 and you.trophies == 0 and not hall.open and hall._trophies[0].visible and hall._trophies[1].visible and not hall._trophies[2].visible, "trophies carried to the gate are hung on its pegs")
	you.global_position = hall.hang_spot() + Vector3(0, 0, 8)
	you.trophies = 1
	hall._physics_process(SelvaHall.HANG_EVERY + 0.05)
	check(hall.hung == 2 and you.trophies == 1, "only at the gate")
	you.global_position = hall.hang_spot()
	var lying := isle.spawn_pickup_at(at + Vector3(3, 0, 0), Pickup.Kind.TROPHY, "trophy")
	for k in SelvaHall.PEGS - 2:
		you.trophies = 2 if k == SelvaHall.PEGS - 3 else 1 # (one more in hand than the gate needs)
		hall._physics_process(SelvaHall.HANG_EVERY + 0.05)
		if k == 0:
			check(not hall.open, "(%d of %d hung, still shut)" % [hall.hung, SelvaHall.PEGS])
	check(hall.open and hall.hung == SelvaHall.PEGS and isle.grid.is_free(isle.grid.to_cell(gate)) and dir_banner(isle).contains("Trophy Hall"), "the last opens the gate, and the way in")
	check(you.trophies == 0 and (not is_instance_valid(lying) or lying.is_queued_for_deletion()) and not you.status_effects().any(func(e: Dictionary) -> bool: return e["icon"] == "thrall_trophy"),
		"open, it wants no more trophies: none stay in hand or lying about")
	var late := isle.spawn_pickup_at(you.global_position, Pickup.Kind.TROPHY, "trophy")
	you.trophies = 0
	isle._scan_pickups_for(you)
	check(you.trophies == 0, "and none can be taken up")
	isle.remove_pickup(late)
	for k in 40:
		hall._physics_process(0.1)
	var way := isle.grid.path(Vector3(4, 0, 96), Vector3(-28, 0, -108))
	check(way.size() > 1 and Vector2(way[-1].x + 28.0, way[-1].z + 108.0).length() < 4.0, "open, there is a way on foot from the Landing to the Hall's floor")
	you.set_physics_process(false)
	await _walk_surface(you, Vector3(-26, isle.ground_at(Vector3(-26, 0, -92)), -92), Vector3(-26, isle.ground_at(Vector3(-26, 0, -101)), -101), "and you can walk through the gate into the Hall")
	check(absf(absf(hall._leaves[0].rotation.y) - SelvaHall.OPEN_ANGLE) < 0.01 and hall._leaves[0].rotation.y == -hall._leaves[1].rotation.y and (hall._leaves[0].global_basis * Vector3.RIGHT).z < 0.0, "its leaves swing in")
	var dais := hall.dais_at()
	var bow := isle.pickups.filter(func(k: Pickup) -> bool: return is_instance_valid(k) and k.kind == Pickup.Kind.WEAPON and k.weapon_id == WeaponDefs.RECURVE)
	var mantle := isle.pickups.filter(func(k: Pickup) -> bool: return is_instance_valid(k) and k.kind == Pickup.Kind.POWER and k.item_id == PowerDefs.MANTLE)
	check(bow.size() == 1 and mantle.size() == 1 and (bow[0] as Pickup).global_position.distance_to(dais) < 2.0 and (mantle[0] as Pickup).global_position.distance_to(dais) < 2.0
		and (bow[0] as Pickup).life > 1000.0, "on the dais inside lie Venadora's Recurve and the Mantle of Leaves, until taken")
	# Open, the Thralls leave no more trophies.
	isle.spawn_zombie("trophy_thrall", at)
	thrall = isle.zombies.back()
	thrall.set_physics_process(false)
	thrall.take_damage(thrall.hp + 1.0, Vector3.ZERO, 0.0, thrall.centre())
	await get_tree().create_timer(SelvaGear.TROPHY_RISE + 0.3).timeout
	check(not isle.pickups.any(func(k: Pickup) -> bool: return is_instance_valid(k) and k.kind == Pickup.Kind.TROPHY and k.global_position.distance_to(at) < 6.0), "once it is open, the Thralls leave no more trophies")
	var fell_at := you.global_position
	you.trophies = 1
	you._kill()
	check(you.trophies == 0 and not isle.pickups.any(func(k: Pickup) -> bool: return is_instance_valid(k) and not k.is_queued_for_deletion() and k.kind == Pickup.Kind.TROPHY and k.global_position.distance_to(fell_at) < 2.0), "nor does anyone who falls")
	you.respawn(fell_at)
	you.guard_left = 0.0
	you.dead = false
	you.hp = you.max_hp()
	# Venadora's Recurve: found only there; its arrows mark the quarry.
	var rd: Dictionary = WeaponDefs.ALL[WeaponDefs.RECURVE]
	var picks := {}
	for k in 400:
		picks[WeaponDefs.pick_random("selvaria")] = true
		picks[WeaponDefs.pick_rare("selvaria")] = true
	check(WeaponDefs.lies_around(WeaponDefs.RECURVE) and not WeaponDefs.random_find(WeaponDefs.RECURVE) and not picks.has(WeaponDefs.RECURVE) and rd["maps"] == ["selvaria"], "the Recurve is never random loot")
	check(WeaponDefs.ALL.keys().find(WeaponDefs.RECURVE) > WeaponDefs.ALL.keys().find("musket"), "it is added after the older weapons (their numbers travel)")
	var was_class := you.class_id
	you.setup_class("ranger")
	you.give_weapon(WeaponDefs.RECURVE)
	check(you.weapon_id() == WeaponDefs.RECURVE and you.can_use(WeaponDefs.RECURVE), "it can be held and shot")
	var shoot_from := hall.hang_spot() + Vector3(0, 0, 3)
	shoot_from.y = isle.ground_at(shoot_from)
	you.global_position = shoot_from
	var foe_at := shoot_from + Vector3(0, 0, 8)
	foe_at.y = isle.ground_at(foe_at)
	isle.spawn_zombie("trophy_thrall", foe_at) # (the gate is open: it leaves no trophy)
	var foe: Zombie = null
	for z: Zombie in isle.zombies:
		if z.is_alive() and z.position.distance_to(foe_at) < 1.5:
			foe = z
	check(foe != null, "(a Thrall to shoot at)")
	if foe == null:
		return
	foe.set_physics_process(false)
	foe.hp = 2000.0
	foe.max_hp = 2000.0
	var from := you.eye_position()
	var shot := isle.spawn_player_arrow(you, from, (foe.centre() - from).normalized() * float(rd["speed"]), 0.0, 40.0, 1.0, 10.0)
	check(shot != null and shot.marks == rd["marks"], "its arrows carry the hunt's mark")
	for k in 400:
		await get_tree().physics_frame
		if foe._mark_time > 0.0:
			break
	var marks: Vector2 = rd["marks"]
	check(foe._mark_time > 0.0 and is_equal_approx(foe._mark_mult, marks.x) and foe.get_node_or_null("QuarryMark") != null, "the enemy hit is marked as the quarry, the hunt's sign over it")
	var hp := foe.hp
	foe.take_damage(10.0, Vector3.ZERO, 0.0, foe.centre())
	check(is_equal_approx(hp - foe.hp, 10.0 * marks.x), "and everyone's blows land %d%% harder" % roundi((marks.x - 1.0) * 100.0))
	foe.release()
	you.setup_class(was_class)
	# The Mantle of Leaves: stand still and you are hidden, anywhere; lost on death.
	var hunt := isle.selva_hunt
	var open_ground := hall.hang_spot() + Vector3(0, 0, 10)
	open_ground.y = isle.ground_at(open_ground)
	you.global_position = open_ground
	you.velocity = Vector3.ZERO
	you.cover_broken_left = 0.0
	check(not hunt.in_thicket(open_ground), "(out in the open)")
	hunt._tick_player(you, 0.5)
	check(you.hidden_left <= 0.0, "without the mantle, nobody is hidden in the open")
	you.activate_power(PowerDefs.MANTLE)
	you.velocity = Vector3(3, 0, 0)
	hunt._tick_player(you, 0.1) # (stillness counts from here)
	you.velocity = Vector3.ZERO
	hunt._tick_player(you, PowerDefs.MANTLE_STILL * 0.5)
	check(you.hidden_left <= 0.0, "with it, not before you have stood still for %d s" % int(PowerDefs.MANTLE_STILL))
	hunt._tick_player(you, PowerDefs.MANTLE_STILL)
	check(you.hidden_left > 0.0 and you.sight_factor() < 0.5, "then you are hidden, anywhere")
	you.velocity = Vector3(3, 0, 0)
	hunt._tick_player(you, 0.1)
	check(you.hidden_left <= 0.0, "moving, you show again")
	you.velocity = Vector3.ZERO
	stood = you.global_position
	you._kill()
	check(not you.has_power(PowerDefs.MANTLE), "and the mantle is lost when you fall")
	you.respawn(stood)
	you.guard_left = 0.0
	you.dead = false
	you.hp = you.max_hp()
	for k: Variant in bow + mantle:
		if is_instance_valid(k):
			isle.remove_pickup(k)
	isle.director.set_process(true)
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame


## Selvaria's own weapons: the Boar Spear (braced, a charge from the front runs onto it and is stopped)
## and the Hunter's Bolas (the first enemy hit rooted, a charging one stopped; bosses shrug them off).
func _selva_weapons(isle: World) -> void:
	var keys := WeaponDefs.ALL.keys()
	check(keys.slice(keys.size() - 10) == [WeaponDefs.RECURVE, WeaponDefs.BOAR_SPEAR, WeaponDefs.HUNTER_BOLAS, "warden_glaive", "lumen_hoop", "frost_axe", "scimitar_queen", "drovers_crook", "sun_sickle", "powder_maul"], "they are added after the older weapons (their numbers travel)")
	var picks := {}
	for k in 600:
		picks[WeaponDefs.pick_random("selvaria")] = true
	var elsewhere := {}
	for k in 600:
		elsewhere[WeaponDefs.pick_random("fontanova")] = true
	check(picks.has(WeaponDefs.BOAR_SPEAR) and picks.has(WeaponDefs.HUNTER_BOLAS) and not elsewhere.has(WeaponDefs.BOAR_SPEAR) and not elsewhere.has(WeaponDefs.HUNTER_BOLAS),
		"both lie about on Selvaria, and only there")
	check(Icons.weapon(WeaponDefs.BOAR_SPEAR) == "boar_spear" and Icons.weapon(WeaponDefs.HUNTER_BOLAS) == "hunter_bolas" and Icons.exists("boar_spear") and Icons.exists("hunter_bolas")
		and Sfx.NAMES.has("spear_braced") and Net.SOUNDS.find("spear_braced") > Net.SOUNDS.find("mantle_hide") and ResourceLoader.exists("res://assets/sounds/spear_braced.ogg"), "with their icons, and the spear's sound")
	isle.director.set_process(false)
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	await get_tree().process_frame
	var you := isle.player
	var was_class := you.class_id
	you.setup_class("infantry")
	you.dead = false
	you.hp = you.max_hp()
	you.give_weapon(WeaponDefs.BOAR_SPEAR)
	check(you.weapon_id() == WeaponDefs.BOAR_SPEAR and BoarSpear.braced(you) and you.status_effects().any(func(e: Dictionary) -> bool: return e["icon"] == "boar_spear+shield"), "the Boar Spear in hand, you are braced, and the status bar says so")
	var spots := isle.tree_spots.duplicate()
	isle.tree_spots.clear()
	var at := Vector3(4, 0, 80)
	at.y = isle.ground_at(at)
	isle.spawn_zombie("bristle_sow", at)
	var sow: Zombie = isle.zombies.back()
	sow.set_physics_process(false)
	var sm := sow.mesenlla_mind as SelvaWildMind
	# Facing her: her charge runs onto the spear.
	you.global_position = at + Vector3(0, 0, 6.0)
	you.yaw = 0.0
	you.rotation.y = 0.0
	you.pitch = 0.0
	you.camera.rotation = Vector3.ZERO
	you.velocity = Vector3.ZERO
	you._status_immune = 0.0
	sm.cooldown = 0.0
	sm._lower(sow, you)
	sm.phase = "charge"
	var ring := (isle.mist_seals.filter(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.TUSK and s.contains(you.global_position)) as Array).front() as MistSeal
	var hp := you.hp
	var her := sow.hp
	ring.strike()
	var thrust := WeaponDefs.DAMAGE * float(WeaponDefs.ALL[WeaponDefs.BOAR_SPEAR]["power"]) * you.damage_multiplier()
	check(you.hp == hp and you.velocity.y <= 0.0, "facing her, her charge runs onto your spear: you take nothing and stay on your feet")
	check(her - sow.hp >= thrust * BoarSpear.POWER * 0.9, "and she takes %d times a thrust (%.0f)" % [int(BoarSpear.POWER), her - sow.hp])
	check(sm.phase == "dazed" and sow._current_anim == "m_stag" and not isle.mist_seals.any(func(s: MistSeal) -> bool: return s.source_id == sow.net_id and not s.struck), "her charge is stopped, the rest of her line fades, and she is dazed")
	check(not BoarSpear.braced(you), "the spear needs a moment before it meets another")
	# Turned away, it is no help.
	you.set_meta("brace_again", 0.0)
	you.rotation.y = PI
	you.yaw = PI
	sm.phase = "graze"
	sm.cooldown = 0.0
	sm._lower(sow, you)
	sm.phase = "charge"
	ring = (isle.mist_seals.filter(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.TUSK and s.contains(you.global_position) and not s.struck) as Array).front() as MistSeal
	hp = you.hp
	you.velocity = Vector3.ZERO
	you._status_immune = 0.0
	you.remove_meta("line_hit_%d" % sow.net_id) # (a line hits each body once: this is another charge)
	ring.strike()
	check(you.hp < hp and you.velocity.length() > 2.0 and sm.phase == "charge", "with your back to her, she tosses you as ever")
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	# Another weapon in hand: not braced.
	you.give_weapon("sword")
	check(not BoarSpear.braced(you), "with another weapon in hand you are not braced")
	# The Hunter's Bolas: rooted, the charge stopped.
	you.rotation.y = 0.0
	you.yaw = 0.0
	you.give_weapon(WeaponDefs.HUNTER_BOLAS)
	sm.phase = "graze"
	sm.cooldown = 0.0
	sow.root_left = 0.0
	sm._lower(sow, you)
	var from := you.eye_position()
	var shot := isle.spawn_player_arrow(you, from, (sow.centre() - from).normalized() * 24.0, 0.0, 20.0, 0.5, 5.0)
	check(shot != null and is_equal_approx(shot.roots, float(WeaponDefs.ALL[WeaponDefs.HUNTER_BOLAS]["roots"])), "the bolas carry their hold")
	for k in 400:
		await get_tree().physics_frame
		if sow.root_left > 0.0:
			break
	check(sow.root_left > 0.0 and sm.phase == "dazed" and not isle.mist_seals.any(func(s: MistSeal) -> bool: return s.source_id == sow.net_id and not s.struck), "the bolas root her, and stop her charge")
	# A god shrugs the bolas off, but not the spear.
	var god_at := at + Vector3(14, 0, 0)
	god_at.y = isle.ground_at(god_at)
	isle.spawn_zombie("venadora", god_at)
	var god: Zombie = isle.zombies.back()
	god.set_physics_process(false)
	var vm := god.mesenlla_mind as VenaMind
	vm.phase = "charge"
	BoarSpear.tangle(god, 2.0)
	check(god.root_left <= 0.0 and vm.phase == "charge", "Venadora shrugs the bolas off")
	BoarSpear.stop(god)
	check(vm.phase == "stunned" and isle.director.banner.contains("spear"), "but run onto a braced spear, she reels")
	isle.tree_spots.assign(spots)
	you.setup_class(was_class)
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	isle.director.set_process(true)
	await get_tree().process_frame


func dir_banner(isle: World) -> String:
	return isle.director.banner


## The White Hart (DEC-024): one a night; it grazes, startles and bolts, never harming anyone; killed, it
## leaves its heart (a relic) and its killer is made the quarry and marked by the hunt.
func _selva_rebuild(isle: World) -> void:
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	var hunt := isle.selva_hunt
	var you := isle.player
	you.dead = false
	you.hp = you.max_hp()
	you.hunted_left = 0.0
	you.cover_broken_left = 0.0
	# The forest's parts: each its own trees and cover.
	var counts := {}
	for t: Vector3 in isle.thickets:
		var n: String = SelvaFlora.zone_at(t.x, t.y)["name"]
		counts[n] = int(counts.get(n, 0)) + 1
	check(int(counts.get("yewdark", 0)) > int(counts.get("beechwood", 0)) * 2, "the Yew Dark is thick with cover, the Beech Height open (%s)" % str(counts))
	check(SelvaFlora.zone_at(54, -84)["name"] == "beechwood" and SelvaFlora.zone_at(-30, -92)["name"] == "yewdark" and SelvaFlora.zone_at(-60, -52)["name"] == "marsh", "the parts lie where meant")
	check(isle.tree_girth.filter(func(g: float) -> bool: return g > 1.0).size() >= SelvaFlora.GIANTS.size(), "the giants stand in the old oak wood")
	# The night: darker under the yews than in the marsh, and darker under trees than in the open.
	var night := isle.selva_night
	check(night != null and night.dark_here(Vector3(-104, 0, -6)) > night.dark_here(Vector3(-60, 0, -52)) * 2.0, "the Yew Dark is the darkest place, the marsh among the lightest")
	check(night.open_at(0, 4) > 0.8 and night.open_at(-104, -6) < 0.5, "the Heart Oak's glade is open to the sky, the yews close over")
	# The lodges as set pieces.
	var spots := {}
	for sp: Dictionary in isle.sanctuary_spots:
		spots[sp["lodge"]] = sp["at"]
	check(spots.size() == 5, "five lodges")
	var space := isle.get_world_3d().direct_space_state
	await get_tree().physics_frame
	var deck: Vector3 = spots[0]
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(deck + Vector3.UP * 3.0, deck + Vector3.DOWN * 3.0))
	check(not down.is_empty() and absf(down["position"].y - deck.y) < 0.15 and isle.terrain.water_top(deck.x, deck.z - 6.0) > isle.terrain.height(deck.x, deck.z - 6.0), "the boathouse's hearth is on its deck, out over the lake")
	var cave: Vector3 = spots[4]
	var mouth := space.intersect_ray(PhysicsRayQueryParameters3D.create(cave + Vector3(-0.707 * 9.0, 1.4, -0.707 * 9.0), cave + Vector3.UP * 1.4))
	check(mouth.is_empty(), "the hermit's hearth is in his cave, and its mouth is open")
	var tower := Vector3(54, 0, -92)
	tower.y = isle.ground_at(tower)
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(tower + Vector3(0, 40, 0), tower))
	check(not top.is_empty() and top["position"].y - tower.y > 15.0, "the Ruined Tower's top stands over the beech canopy (%.0f m)" % (top.get("position", tower).y - tower.y))
	var last := PI * 0.5 + deg_to_rad(MapSelva.STAIR_TURN - 10.0) # (its last flight, above where it starts)
	var stair := tower + Vector3(cos(last) * 4.6, 50, sin(last) * 4.6)
	var landing := space.intersect_ray(PhysicsRayQueryParameters3D.create(stair, stair + Vector3.DOWN * 60.0))
	check(not landing.is_empty() and top.get("position", tower).y - landing["position"].y < 1.0, "and its stair climbs all the way up")
	check(not isle.smoke_cover.is_empty() and hunt.in_thicket(Vector3(isle.smoke_cover[0].x, 0, isle.smoke_cover[0].y)), "the charcoal clamp's smoke hides you")
	# Losing the hunt: hidden in a thicket and out of sight, a hunter loses you, and beats the thickets.
	var g: Vector3 = Vector3.INF
	for t: Vector3 in isle.thickets:
		var at := Vector3(t.x, 0, t.y)
		if isle.grid.is_free(isle.grid.to_cell(at)) and Vector2(t.x, t.y).length() > 40.0 and isle.thickets.filter(func(o: Vector3) -> bool: return Vector2(o.x - t.x, o.y - t.y).length() < SelvaStealth.SEARCH_REACH + o.z).size() >= 2:
			g = t
			break
	check(g != Vector3.INF, "(a thicket with others near it)")
	var inside := Vector3(g.x, 0, g.y)
	inside.y = isle.ground_at(inside)
	you.global_position = inside
	hunt._tick_player(you, 0.05)
	check(you.hidden_left > 0.0 and SelvaStealth.hidden(isle, you), "in a thicket you are hidden")
	isle.spawn_zombie("trophy_thrall", inside + Vector3(16, 0, 0))
	var thrall: Zombie = isle.zombies.back()
	check(SelvaStealth.loses(thrall, you, SelvaStealth.LOSE_TIME + 0.1) and not SelvaStealth.loses(thrall, you, SelvaStealth.LOSE_TIME - 0.5), "a hunter loses you once you have been hidden out of its sight a while")
	isle.spawn_zombie("venadora_hound", inside + Vector3(-16, 0, 0))
	var hound: Zombie = isle.zombies.back()
	check(not SelvaStealth.loses(hound, you, 30.0), "a hound never loses your scent")
	hound.release()
	# It saw you out in the open, and you slipped into a thicket out of its sight.
	var seen := inside + Vector3(16, 0, 0)
	seen.y = isle.ground_at(seen)
	thrall.position = inside + Vector3(30, 0, 0)
	thrall.position.y = isle.ground_at(thrall.position)
	thrall._start_chase(seen)
	thrall._seen_at = seen
	thrall.rotation.y = PI * 0.5 # (looking away)
	# (Real frames: a walker's paths are rationed each frame by the world.)
	var searched := false
	var started := isle.now
	while isle.now - started < 8.0:
		hunt._tick_player(you, get_physics_process_delta_time())
		await get_tree().physics_frame
		if thrall.state == Zombie.State.SEARCH and thrall._beat_from != Vector3.INF:
			searched = true
			break
	check(searched and thrall._beaten.size() == 1, "out of its sight, it goes to beat through the thickets where it saw you")
	var moved_from := thrall.position
	started = isle.now
	while isle.now - started < 3.0 and thrall.state == Zombie.State.SEARCH:
		hunt._tick_player(you, get_physics_process_delta_time())
		await get_tree().physics_frame
	check(thrall.position.distance_to(moved_from) > 2.0, "and it goes")
	while SelvaStealth.next_beat(thrall) != Vector3.INF:
		pass
	check(thrall._beaten.size() >= 1 and thrall._beaten.size() <= SelvaStealth.BEAT_MOST, "a few of them, nearest first (%d)" % thrall._beaten.size())
	# The ambush.
	thrall.state = Zombie.State.ROAM
	thrall._stun = 0.0
	var hidden_blow := you.modify_damage(thrall, 10.0)
	check(is_equal_approx(hidden_blow, 10.0 * (1.0 + SelvaStealth.AMBUSH)) and thrall._stun > 0.0, "a blow from hiding on an unaware enemy is an ambush: more damage, and it staggers")
	you.global_position = inside + Vector3(30, 0, 0)
	you.global_position.y = isle.ground_at(you.global_position)
	hunt._tick_player(you, 0.05)
	hunt._tick_player(you, 0.05)
	thrall._stun = 0.0
	check(you.hidden_left <= 0.0 and is_equal_approx(you.modify_damage(thrall, 10.0), 10.0), "a shot from the open at a roaming one is only a shot")
	thrall.state = Zombie.State.SEARCH
	check(is_equal_approx(you.modify_damage(thrall, 10.0), 10.0 * (1.0 + SelvaStealth.AMBUSH)) and thrall._stun == 0.0, "but one searching for you is ambushed from anywhere, without the stagger")
	thrall.state = Zombie.State.CHASE
	check(is_equal_approx(you.modify_damage(thrall, 10.0), 10.0), "and one hunting you is not")
	thrall.release()
	# The night in acts: the second horn looses Venadora's pack on the quarry, out of their sight.
	hunt._pick_quarry()
	var before_hounds := isle.count_type("venadora_hound")
	isle.director.loose_hounds()
	var pack := isle.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "venadora_hound" and z.is_alive())
	check(pack.size() == before_hounds + SelvaWildMind.PACK and pack.all(func(z: Zombie) -> bool: return z.state == Zombie.State.CHASE and z.position.distance_to(you.global_position) > Director.LOOSE_FROM - 3.0),
		"the pack is loosed on the quarry from out in the forest, on their trail at once")
	# A kindled lodge's fire keeps the hounds off.
	var lodge := hunt.lit_lodge()
	var hearth: Vector3 = lodge["at"]
	you.global_position = hearth
	hunt.kindle = 1.0
	var lead: Zombie = pack[0]
	lead.position = hearth + Vector3(SelvaHunt.LODGE_REACH + 1.0, 0, 0)
	lead.position.y = isle.ground_at(lead.position)
	lead._sees = true
	var lm := lead.mesenlla_mind as SelvaWildMind
	lm.phase = ""
	lm.cooldown = 0.0
	lm._bayed_at = isle.now
	for k in 40:
		lm.tick(lead, you, Vector3.ZERO, lead.position.distance_to(you.global_position), 0.05)
	check(lm.phase != "crouch" and lm.phase != "leap" and Vector2(lead.position.x - hearth.x, lead.position.z - hearth.z).length() > SelvaHunt.LODGE_REACH, "a hound will not come into a kindled lodge's light after you")
	for z: Zombie in pack:
		z.release()
	check(SelvaHunt.HOUNDS_HORN == 1 and Director.MASTER_HORN == 2, "the pack comes with the first horn, the Master with the second")


## The Archer of the Hunt, Selvaria's one enemy that fights from afar (Mario, 14 Dec 2026): it keeps its
## distance, draws with a tell every phone sees, looses its own arrow, and a stun in the draw spoils it.
func _selva_archer(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["selva_archer"]
	check(Icons.exists(def["icon"]) and def["maps"] == ["selvaria"] and Game.zombie_pool_plan().get("selva_archer", 0) > Director.ARCHERS_MOST
		and SelvaMind.handles("selva_archer") and SelvaGear.GEARED.has("selva_archer") and Zombie.BODY_FILES.has("selva_archer"), "the Archer of the Hunt is Selvaria's, with its icon, its clothes, its body and its mind")
	check(Net.ANIMS.has("BowDraw") and Net.ANIMS.has("BowLoose") and BodyAnim.POSES.has("BowDraw") and BodyAnim.POSES.has("BowLoose") and Net.ANIMS.size() <= 63, "its draw and its loose are seen on every phone")
	var sounds := ["sarcher_draw", "sarcher_loose", "sarcher_voice", "sarcher_hurt", "sarcher_death"]
	check(sounds.all(func(n: String) -> bool: return Sfx.NAMES.has(n) and Net.SOUNDS.has(n) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % n))
		and Net.SOUNDS.find("sarcher_draw") == Net.SOUNDS.find("nightowl_death") + 1, "its bow and its voice are heard, the sounds added after the older ones")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	var you := isle.player
	you.dead = false
	you.hp = you.max_hp()
	you.hunted_left = 0.0
	you.hidden_left = 0.0
	var here := Vector3(14, 0, 22)
	here.y = isle.ground_at(here)
	you.global_position = here
	you.velocity = Vector3.ZERO
	var at := Vector3(14, 0, 7)
	at.y = isle.ground_at(at)
	isle.spawn_zombie("selva_archer", at)
	var z: Zombie = isle.zombies.back()
	var mind := z.mesenlla_mind as SelvaMind
	check(mind != null and z.type_id == "selva_archer", "it rises with its own mind")
	if mind == null:
		return
	var drew := false
	var told := false
	var loosed := false
	var arrow := false
	for k in 480:
		you.global_position = here
		await frames(1)
		if mind.phase == "draw":
			drew = true
			told = told or z.is_warning()
		elif drew and mind.phase == "after":
			loosed = true
			arrow = isle._projectiles.any(func(p: Projectile) -> bool: return is_instance_valid(p) and p.source == "selva_archer")
			break
	check(drew and told, "it draws on you from afar, and the draw is a tell")
	check(loosed and arrow, "then looses its own arrow at you")
	var hit := false
	for k in 60:
		you.global_position = here
		await frames(1)
		hit = hit or you.hp < you.max_hp()
	check(hit, "which flies true at someone standing still (%.0f of %.0f)" % [you.hp, you.max_hp()])
	# Struck in its draw, the shot is spoilt.
	mind.phase = ""
	mind.cooldown = 0.0
	var spoilt := false
	for k in 240:
		you.global_position = here
		await frames(1)
		if mind.phase == "draw":
			z.flinch(0.5)
			spoilt = mind.phase != "draw" and not z.is_warning()
			break
	check(spoilt, "a stun in its draw spoils the shot")
	for k in 45:
		you.global_position = here
		await frames(1) # (until the flinch has passed)
	# Come close, and it backs away. (From where it first stood: it slips aside by chance, and where a thicket is between
	# you it comes to look for you, as it should.)
	z.position = at
	z._stun = 0.0
	mind.phase = ""
	mind.cooldown = 99.0
	var near := z.position + (here - z.position).normalized() * 5.0
	near.y = isle.ground_at(near)
	var start := Vector2(near.x - z.position.x, near.z - z.position.z).length()
	for k in 90:
		you.global_position = near
		await frames(1)
	var now := Vector2(near.x - z.position.x, near.z - z.position.z).length()
	check(now > start + 1.5, "come within its reach and it backs away to shoot again (%.1f to %.1f m)" % [start, now])
	# Only so many out at once.
	var dir := isle.director
	for k in Director.ARCHERS_MOST:
		isle.spawn_zombie("selva_archer", at + Vector3(k * 1.5, 0, -4))
	var picks := {}
	var was := dir.elapsed
	dir.elapsed = 600.0
	for k in 400:
		picks[dir._pick_roamer()] = true
	dir.elapsed = was # (the hunt's clock: which lodge is lit, for the tests after this one)
	check(not picks.has("selva_archer"), "no more than %d Archers out at once" % Director.ARCHERS_MOST)
	for other: Zombie in isle.zombies.duplicate():
		other.release()
	you.hp = you.max_hp()
	await get_tree().process_frame


func _hounds_and_owls(isle: World) -> void:
	for id: String in ["venadora_hound", "night_owl"]:
		var def: Dictionary = ZombieDefs.ALL[id]
		check(Icons.exists(id) and def["maps"] == ["selvaria"] and Game.zombie_pool_plan().get(id, 0) > 0 and MesenllaModels.KINDS.has(id) and SelvaWildMind.WILD.has(id),
			"%s is Selvaria's, with its icon, its rig and its mind" % def["name"])
	check(ZombieDefs.ALL["night_owl"].get("flies", false) and MesenllaModels.FLYERS.has("night_owl"), "the owl flies, on a bird's rig")
	var sounds := ["vhound_bay", "vhound_snarl", "vhound_bite", "vhound_hurt", "vhound_death", "nightowl_hoot", "nightowl_screech", "nightowl_hurt", "nightowl_death"]
	check(sounds.all(func(n: String) -> bool: return Sfx.NAMES.has(n) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % n))
		and Net.SOUNDS.find("vhound_bay") == Net.SOUNDS.find("dawn_selvaria") + 1 and Net.SOUNDS.find("sarcher_draw") == Net.SOUNDS.find("nightowl_death") + 1, "their sounds are heard, added after the older ones")
	check(MistSeal.Style.LUNGE == MistSeal.Style.WARDWAVE - 1 and MistSeal.STRIKE_SOUNDS[MistSeal.Style.LUNGE] == "vhound_bite", "the hound's leap came before Astravale's marks, and lands with a bite")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	var dir := isle.director
	var you := isle.player
	you.dead = false
	you.hp = you.max_hp()
	you.hunted_left = 0.0
	you.hidden_left = 0.0
	var at := Vector3(0, 0, 20)
	at.y = isle.ground_at(at)
	# A pack: the first its leader, the others close by and following it.
	isle.spawn_zombie("venadora_hound", at)
	var lead: Zombie = isle.zombies.back()
	dir._hound_pack(lead)
	var pack := isle.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "venadora_hound" and z.is_alive())
	check(pack.size() == SelvaWildMind.PACK and pack.all(func(z: Zombie) -> bool: return z == lead or ((z.mesenlla_mind as SelvaWildMind).leader == lead and z.position.distance_to(lead.position) < 4.0)),
		"hounds come in packs of %d, following the first (%d)" % [SelvaWildMind.PACK, pack.size()])
	var picks := {}
	for k in 400:
		dir.elapsed = 400.0
		picks[dir._pick_roamer()] = true
	check(picks.has("venadora_hound") and picks.has("night_owl"), "both roam Selvaria by night")
	for k in SelvaWildMind.HOUND_MOST - SelvaWildMind.PACK - SelvaWildMind.PACK + 1:
		isle.spawn_zombie("venadora_hound", at + Vector3(k * 1.5 - 2.0, 0, -6))
	picks.clear()
	for k in 400:
		picks[dir._pick_roamer()] = true
	check(not picks.has("venadora_hound"), "no more than %d hounds out at once (%d)" % [SelvaWildMind.HOUND_MOST, isle.count_type("venadora_hound")])
	for z: Zombie in isle.zombies.duplicate():
		if z not in pack:
			z.release()
	# The bay: the first to see you from afar bays, its pack comes running.
	var hm := lead.mesenlla_mind as SelvaWildMind
	you.global_position = at + Vector3(0, 0, 14)
	lead.rotation.y = 0.0
	lead._sees = true
	hm.tick(lead, you, Vector3.ZERO, 14.0, 0.05)
	check(hm.phase == "bay" and lead._current_anim == "m_howl", "seeing you from afar, a hound bays: head up, jaw wide")
	var other := pack.filter(func(z: Zombie) -> bool: return z != lead)[0] as Zombie
	var om := other.mesenlla_mind as SelvaWildMind
	other._sees = true
	om.tick(other, you, Vector3.ZERO, 14.0, 0.05)
	check(om.phase != "bay", "one bay a pack: the others do not bay over it")
	hm.left = 0.01
	hm.tick(lead, you, Vector3.ZERO, 14.0, 0.05)
	check(hm.phase == "" and pack.all(func(z: Zombie) -> bool: return z.state == Zombie.State.CHASE), "then its whole pack comes running")
	# Scent: a thicket hides you from the dead, not from a hound close by.
	var thrall_ok := isle.spawn_zombie("trophy_thrall", at + Vector3(1.5, 0, 0))
	var thrall: Zombie = isle.zombies.back()
	you.global_position = at + Vector3(0, 0, 12)
	you.hidden_left = 5.0
	thrall.rotation.y = 0.0
	lead.rotation.y = 0.0
	var to := you.global_position - lead.position
	var clear := isle.has_line_of_sight(lead.position + Vector3.UP * lead.height * 0.85, you.eye_position())
	check(not thrall_ok or not clear or not thrall._can_see(you, you.global_position - thrall.position, 12.0), "in a thicket, the dead lose you")
	check(not clear or lead._can_see(you, to, 12.0), "but a hound finds you by scent")
	check(not lead._can_see(you, to, SelvaWildMind.HOUND_NOSE + 6.0) or float(ZombieDefs.ALL["venadora_hound"]["sight"]) * you.sight_factor() > SelvaWildMind.HOUND_NOSE + 6.0, "only close by")
	you.hidden_left = 0.0
	if thrall_ok:
		thrall.release()
	# The lunge: in turns, each crouching first, the ground marked where you stand.
	you.global_position = at + Vector3(0, 0, 4.5)
	hm.cooldown = 0.0
	om.cooldown = 0.0
	hm.tick(lead, you, Vector3.ZERO, 4.5, 0.05)
	var ring := isle.mist_seals.filter(func(m: MistSeal) -> bool: return m.source_id == lead.net_id)
	check(hm.phase == "crouch" and lead._current_anim == "m_rear" and lead.is_warning() and ring.size() == 1 and ring[0].style == MistSeal.Style.LUNGE
		and Vector2(ring[0].global_position.x - you.global_position.x, ring[0].global_position.z - you.global_position.z).length() < 0.2, "a hound crouches to spring, the ground marked where you stand")
	other.global_position = at + Vector3(2.0, 0, 0)
	om.tick(other, you, Vector3.ZERO, 4.7, 0.05)
	check(om.phase != "crouch", "and its pack waits its turn")
	hm.left = 0.01
	hm.tick(lead, you, Vector3.ZERO, 4.5, 0.05)
	check(hm.phase == "leap" and lead._current_anim == "m_lunge", "then leaps")
	for k in int(SelvaWildMind.LEAP_TIME / 0.05) + 2:
		hm.tick(lead, you, Vector3.ZERO, 1.0, 0.05)
	var landed := Vector2(lead.position.x - you.global_position.x, lead.position.z - you.global_position.z).length()
	check(hm.phase == "worry" and landed > 0.4 and landed < 1.3 and absf(lead.position.y - isle.ground_at(lead.position)) < 0.05, "and lands at you, not inside you (%.1f m)" % landed)
	var before := you.hp
	for k in 30:
		for m: MistSeal in isle.mist_seals.duplicate():
			if is_instance_valid(m):
				m._physics_process(0.05)
	check(you.hp < before and you.slowed_left > 0.0, "its bite hurts and drags at you (%.0f, slowed %.1f s)" % [before - you.hp, you.slowed_left])
	# A stun breaks its crouch.
	hm.phase = "crouch"
	hm.left = 0.3
	lead._stun = 0.5
	hm.tick(lead, you, Vector3.ZERO, 4.5, 0.05)
	check(hm.phase == "", "struck off its feet, it does not leap")
	lead._stun = 0.0
	for z: Zombie in pack:
		z.release()
	# The owl: it hoots, and the hunt sees you.
	you.hp = you.max_hp()
	you.slowed_left = 0.0
	isle.spawn_zombie("night_owl", at + Vector3(0, 8, 0))
	var owl: Zombie = isle.zombies.back()
	var wm := owl.mesenlla_mind as SelvaWildMind
	you.global_position = at + Vector3(0, 0, 10)
	owl._sees = true
	wm.cooldown_b = 0.0
	wm.tick(owl, you, Vector3.ZERO, 12.0, 0.05)
	check(wm.phase == "hoot" and owl._current_anim == "m_howl" and you.hunted_left == 0.0, "an owl that sees you hangs in the air and hoots")
	wm.left = 0.01
	wm.tick(owl, you, Vector3.ZERO, 12.0, 0.05)
	check(wm.phase == "" and absf(you.hunted_left - SelvaWildMind.OWL_REVEAL) < 0.1 and you.is_lit(), "then the hunt sees you, wherever you hide")
	check(wm.cooldown_b > SelvaWildMind.HOOT_EVERY * 0.5, "and it does not hoot again for a while")
	wm.cooldown_b = 0.0
	wm.tick(owl, you, Vector3.ZERO, 12.0, 0.05)
	check(wm.phase != "hoot", "nor at someone the hunt already sees")
	owl.release()
	you.hunted_left = 0.0


func _white_hart(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["white_hart"]
	check(Icons.exists("white_hart") and Icons.exists("hart_heart") and def["maps"] == ["selvaria"] and Game.zombie_pool_plan().get("white_hart", 0) == 1 and MesenllaModels.KINDS.has("white_hart"),
		"the White Hart is Selvaria's, on a rig of its own, with its icon and its heart's")
	check(ZombieDefs.roams("white_hart", 121.0, "selvaria") and not ZombieDefs.roams("white_hart", 60.0, "selvaria") and float(def["damage"]) == 0.0, "it comes after the first two minutes, and harms nobody")
	check(["hart_alarm", "hart_flee", "hart_voice", "hart_hurt", "hart_death", "hart_slain"].all(func(n: String) -> bool: return Sfx.NAMES.has(n) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % n))
		and Net.SOUNDS.find("hart_alarm") == Net.SOUNDS.find("tick_death") + 1, "its sounds are heard, added after the older ones")
	var relic: Dictionary = PowerDefs.ALL[PowerDefs.HART]
	check(relic.get("relic", false) and relic["maps"] == ["selvaria"] and float(relic["weight"]) == 0.0 and PowerDefs.pick_potion("selvaria") != PowerDefs.HART, "its heart is a relic, never random loot")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	var dir := isle.director
	var hunt := isle.selva_hunt
	var you := isle.player
	you.dead = false
	you.hp = you.max_hp()
	you.hunted_left = 0.0
	dir.hart_slain = false
	var at := Vector3(0, 0, 20)
	at.y = isle.ground_at(at)
	you.global_position = at + Vector3(0, 0, 60)
	isle.spawn_zombie("white_hart", at)
	var hart: Zombie = isle.zombies.back()
	var hm := hart.mesenlla_mind as SelvaWildMind
	var picks := {}
	for k in 300:
		dir.elapsed = 400.0
		picks[dir._pick_roamer()] = true
	check(not picks.has("white_hart"), "only one at a time")
	# Grazing; startled by whoever it sees; bolting away.
	hm.tick(hart, you, Vector3.ZERO, 60.0, 0.05)
	check(hm.phase == "graze", "it grazes, nobody near")
	you.global_position = at + Vector3(0, 0, SelvaWildMind.HART_ALERT - 6.0)
	hart.rotation.y = 0.0
	var saw := isle.has_line_of_sight(hart.position + Vector3.UP * 1.6, you.eye_position())
	hm.tick(hart, you, Vector3.ZERO, 14.0, 0.05)
	check(not saw or (hm.phase == "startle" and hart._current_anim == "m_rear"), "seeing you near, it startles: head up, ears forward")
	hm.phase = "startle"
	hm.left = 0.01
	hm.tick(hart, you, Vector3.ZERO, 14.0, 0.05)
	var away_before := hart.position.distance_to(you.global_position)
	check(hm.phase == "bolt" and hart._current_anim == "m_beast" and hm._goal.distance_to(you.global_position) > away_before, "then bolts away from you")
	var step := _frame_step(hart)
	for k in int(2.0 / step):
		hart._physics_process(step)
	check(hart.position.distance_to(you.global_position) > away_before + 4.0, "and runs (%.0f m off, from %.0f)" % [hart.position.distance_to(you.global_position), away_before])
	check(not isle.mist_seals.any(func(s: MistSeal) -> bool: return s.source_id == hart.net_id) and you.hp == you.max_hp(), "it never harms anyone")
	# Killed: its heart left behind, its killer the quarry and marked.
	hunt.quarry = 0
	hart.take_damage(hart.hp + 1.0, Vector3.ZERO, 0.0, hart.centre())
	var hearts := isle.pickups.filter(func(k: Pickup) -> bool: return is_instance_valid(k) and k.item_id == PowerDefs.HART)
	check(not hart.is_alive() and hearts.size() == 1 and hearts[0].global_position.distance_to(hart.position) < 2.0, "killed, it leaves its heart where it fell")
	check(hunt.quarry == isle.peer_of(you) and you.hunted_left > 0.0 and you.is_lit() and dir.banner.contains("White Hart"), "and whoever killed it is the hunt's quarry, marked")
	check(dir.hart_slain, "the night will send no other")
	picks.clear()
	for k in 300:
		picks[dir._pick_roamer()] = true
	check(not picks.has("white_hart"), "none comes after it")
	# Its heart: swifter, healing, lost on death.
	you.activate_power(PowerDefs.HART)
	check(you.has_power(PowerDefs.HART) and PowerDefs.relic_banner(PowerDefs.HART).contains("White Hart"), "taken up, the heart says what it is")
	you.powers.erase(PowerDefs.HART)
	you.hp = you.max_hp() * 0.5
	var hp := you.hp
	you._tick_powers(1.0)
	var own := you.hp - hp # (whatever else heals you meanwhile)
	you.activate_power(PowerDefs.HART)
	you.hp = you.max_hp() * 0.5
	you._tick_powers(1.0)
	check(is_equal_approx(you.hp - hp - own, PowerDefs.HART_REGEN), "it heals %d health a second" % int(PowerDefs.HART_REGEN))
	var stood := you.global_position
	you._kill()
	check(not you.has_power(PowerDefs.HART), "and is lost when you fall")
	you.respawn(stood)
	you.guard_left = 0.0
	you.dead = false
	you.hp = you.max_hp()
	you.hunted_left = 0.0
	hunt.quarry = 0
	dir.hart_slain = false
	for k: Pickup in hearts:
		if is_instance_valid(k):
			k.queue_free()
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame


## How long one of the engine's physics frames really is here, as move_and_slide moves a body: the checks
## run at a fixed rate (--fixed-fps), which get_physics_process_delta_time() does not tell (LL-034).
func _frame_step(body: CharacterBody3D) -> float:
	var was := body.velocity
	var at := body.global_position
	body.velocity = Vector3(1.0, 0, 0)
	body.move_and_slide()
	var moved := Vector2(body.global_position.x - at.x, body.global_position.z - at.z).length()
	body.global_position = at
	body.velocity = was
	return moved if moved > 0.0001 else 1.0 / Engine.physics_ticks_per_second


func _hp_reset(v: Zombie, mind: VenaMind) -> void:
	v.hp = v.max_hp * VenaMind.FLEE_AT - 1.0
	mind._hp_at_tell = v.hp


## The Master of the Horn: comes with the second horn; while he lives the lodges go dark early and every
## horn sends the herd; his spear, bolas and horn each come with a tell; killed, the night is as it was.
func _selva_master(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["selva_master"]
	check(def.get("miniboss", false) and Icons.exists(def["icon"]) and def["maps"] == ["selvaria"] and Game.zombie_pool_plan().get("selva_master", 0) == 1 and not ZombieDefs.roams("selva_master", 9000.0, "selvaria"),
		"the Master of the Horn is Selvaria's miniboss, with his icon, never one of the roamers")
	check(Net.ANIMS.has("HornBlow") and BodyAnim.POSES.has("HornBlow") and Net.ANIMS.size() <= 63, "his horn raised to his lips is seen on every phone")
	check(["master_voice", "master_hurt", "master_death", "master_horn", "master_spear_draw", "master_spear_hit", "master_bolas_whirl", "master_bolas_wrap", "master_arrives"].all(func(s: String) -> bool: return Sfx.NAMES.has(s) and Net.SOUNDS.has(s) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % s))
		and Net.SOUNDS.find("master_voice") == Net.SOUNDS.find("hunted_trample") + 1, "his voice, horn, spear and bolas are heard, their sounds added after the older ones")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	var hunt := isle.selva_hunt
	var dir := isle.director
	var you := isle.player
	you.dead = false
	you.guard_left = 0.0
	dir._court_came.erase("selva_master")
	dir.elapsed = SelvaHunt.HORN_EVERY * (Director.MASTER_HORN - 1) + 5.0
	dir._next_stampede = 99999.0
	dir._tick_selvaria()
	check(not isle.zombies.any(func(z: Zombie) -> bool: return z.type_id == "selva_master"), "he is not out before the second horn")
	dir.elapsed = SelvaHunt.HORN_EVERY * Director.MASTER_HORN + 1.0
	dir._tick_selvaria()
	dir._tick_selvaria()
	var masters := isle.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "selva_master" and z.is_alive())
	check(masters.size() == 1 and dir.banner.contains("Master of the Horn"), "with the second horn he joins the hunt, once, and says so")
	if masters.is_empty():
		return
	var m: Zombie = masters[0]
	var nearest := 9999.0
	for p: Target in isle.players:
		nearest = minf(nearest, p.global_position.distance_to(m.position))
	check(nearest >= Director.MASTER_FROM - 1.0, "he comes out of the forest, not at anyone's elbow (%.0f m)" % nearest)
	hunt._physics_process(0.016)
	check(hunt.master_alive, "the hunt knows he is out")
	var horn_start := SelvaHunt.HORN_EVERY * Director.MASTER_HORN
	check(not hunt.dark_early(horn_start + 10.0) and hunt.dark_early(horn_start + SelvaHunt.MASTER_LIT + 1.0), "while he lives, the lit lodge goes dark early, before the next horn")
	dir.elapsed = horn_start + SelvaHunt.MASTER_LIT + 1.0
	check(hunt.lit_lodge().is_empty() and not hunt.calm_at(you.global_position), "and then there is nowhere to hide")
	var herds := isle.stampedes.size()
	dir.elapsed = horn_start + 1.0 # (at the horn itself, the new lodge is lit)
	hunt._horn = 3
	hunt._sound_horn(false)
	check(isle.stampedes.size() == herds + 1, "every horn sends the herd while he lives")
	hunt._horn = SelvaHunt.horn_at(dir.elapsed) # (back to the night's own horn)
	for st: SelvaStampede in isle.stampedes.duplicate():
		st.queue_free()
	await get_tree().process_frame
	# His spear: a line of rings from him past you, the spear itself at its far end.
	var mind := m.mesenlla_mind as SelvaMind
	var at := m.position + Vector3(0, 0, 12.0)
	at.y = isle.ground_at(at)
	you.global_position = at
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	you.velocity = Vector3.ZERO # (no running start from earlier checks to aim ahead of)
	mind._spear(m, you)
	var rings := isle.mist_seals.filter(func(s: MistSeal) -> bool: return s.style in [MistSeal.Style.SPEAR, MistSeal.Style.SPEAR_PATH])
	var ends := rings.filter(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.SPEAR)
	var on_line := rings.all(func(s: MistSeal) -> bool: return absf(s.position.x - m.position.x) < 1.5)
	check(rings.size() >= 8 and ends.size() == 1 and on_line and m.is_warning(), "his spear is marked: a line of rings from him past you, %d of them" % rings.size())
	check(rings.any(func(s: MistSeal) -> bool: return s.contains(you.global_position)), "and you stand in it")
	var hp := you.hp
	for s: MistSeal in rings:
		s.strike()
	check(you.hp < hp, "the spear hurts whoever it passes")
	# A stun in his tell breaks it.
	mind.phase = ""
	mind._bolas(m, you)
	var bolas: MistSeal = isle.mist_seals.back()
	check(bolas.style == MistSeal.Style.BOLAS and bolas.contains(you.global_position), "his bolas are marked round you")
	mind.interrupt(m)
	check(not isle.mist_seals.has(bolas) or bolas.struck, "a stun in his tell breaks it: the bolas never come")
	mind.phase = ""
	mind._bolas(m, you)
	you._status_immune = 0.0
	(isle.mist_seals.back() as MistSeal).strike()
	check(you.rooted_left > 0.0, "caught, they root you")
	you.rooted_left = 0.0
	# His horn: a cone before him that throws you back; not behind him.
	you.global_position = m.position + Vector3(0, 0, 4.0)
	you.velocity = Vector3.ZERO
	mind.phase = ""
	mind._horn(m, you)
	var horn: MistSeal = isle.mist_seals.back()
	var behind := m.position + Vector3(0, 0, -4.0)
	check(horn.style == MistSeal.Style.HORN and horn.contains(you.global_position) and not horn.contains(behind), "his horn's blast is a cone before him, not behind")
	horn.strike()
	check(you.velocity.z > SelvaMind.HORN_KNOCK * 0.5, "and throws you back from him")
	# Killed, the night is as it was.
	m.take_damage(m.hp + 1.0, Vector3.ZERO, 0.0, m.centre())
	hunt._physics_process(0.016)
	check(not hunt.master_alive and not hunt.dark_early(horn_start + SelvaHunt.MASTER_LIT + 1.0) and dir.banner.contains("goes on"), "killed, he has his last words, and the lodges stay lit until each next horn again")
	for k in int(SelvaHunt.FALLEN_TELL / 0.1) + 2:
		hunt._physics_process(0.1)
	check(dir.banner.contains("is dead"), "then everyone is told what his fall changes")
	herds = isle.stampedes.size()
	hunt._sound_horn(false)
	check(isle.stampedes.size() == herds, "and the horns no longer send the herd")
	hunt._horn = SelvaHunt.horn_at(dir.elapsed)
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	for st: SelvaStampede in isle.stampedes.duplicate():
		st.queue_free()
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	await get_tree().process_frame
	dir._court_came.erase("selva_master")
	dir.elapsed = 0.0
	hunt._horn = -1


## The Hunted: a stampede runs a marked lane and tramples players and the dead alike; bots keep out of it.
func _selva_hunted(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["selva_hunted"]
	check(def.get("hazard", false) and Icons.exists(def["icon"]) and def["maps"] == ["selvaria"] and not ZombieDefs.roams("selva_hunted", 9000.0, "selvaria"),
		"the Hunted are a hazard of Selvaria with an icon, never one of the night's roamers")
	check(CodexPanel.enemy_note("selva_hunted") == "Cannot be killed" and CodexPanel.HIDDEN_HAZARD.begins_with("Live through"), "the Codex says they cannot be killed, and what it takes to learn of them")
	check(["hunted_rumble", "hunted_birds", "hunted_call", "hunted_gallop", "hunted_trample"].all(func(s: String) -> bool: return Sfx.NAMES.has(s) and Net.SOUNDS.has(s) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % s)),
		"their rumble, birds, call, gallop and trample are heard")
	var after_older := Net.SOUNDS.find("flask_sour") + 1
	check(Net.SOUNDS.slice(after_older, after_older + 5) == ["hunted_rumble", "hunted_birds", "hunted_call", "hunted_gallop", "hunted_trample"], "their sounds were added after the older ones, where adding moves no other sound")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	var you := isle.player
	you.dead = false
	you.guard_left = 0.0
	you.spore_left = 0.0
	# A lane is always on walkable ground, about its length, and never through the lit lodge.
	var lodge: Vector3 = isle.selva_hunt.lit_lodge()["at"]
	var lanes := 0
	var bad := 0
	for k in 40:
		var near := lodge + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30))
		var lane := SelvaStampede.pick_lane(isle, near)
		if lane.is_empty():
			continue
		lanes += 1
		var a: Vector3 = lane[0]
		var b: Vector3 = lane[1]
		var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var along := clampf((lodge - a).dot(dir), 0.0, SelvaStampede.LENGTH)
		var off := Vector2(a.x + dir.x * along - lodge.x, a.z + dir.z * along - lodge.z).length()
		if not isle.terrain.is_walkable(a.x, a.z) or not isle.terrain.is_walkable(b.x, b.z) or absf(Vector2(b.x - a.x, b.z - a.z).length() - SelvaStampede.LENGTH) > 0.5 or off < SelvaHunt.LODGE_REACH + SelvaStampede.WIDTH:
			bad += 1
	check(lanes >= 10 and bad == 0, "lanes cross walkable ground and pass the lit lodge by (%d lanes, %d bad)" % [lanes, bad])
	# One across you and a Beater; another of the party stands clear.
	var at := Vector3(0, 0, 24)
	at.y = isle.ground_at(at)
	you.global_position = at
	var a := at + Vector3(0, 0, -40)
	var b := at + Vector3(0, 0, 40)
	a.y = isle.ground_at(a)
	b.y = isle.ground_at(b)
	var b_at := at + Vector3(1.0, 0, 8.0)
	b_at.y = isle.ground_at(b_at)
	isle.spawn_zombie("selva_beater", b_at)
	var beater: Zombie = isle.zombies.back()
	beater.stun(60.0)
	var s := isle.selva_stampede(a, b)
	check(isle.stampedes.has(s) and isle.ground_shunned(at) and not isle.ground_shunned(at + Vector3(SelvaStampede.WIDTH + 3.0, 0, 0)),
		"its lane is marked: shunned ground for bots from the first moment, and only the lane")
	var out := isle.off_shunned(at)
	check(not isle.ground_shunned(out) and out.distance_to(at) < SelvaStampede.WIDTH + 6.0, "a bot in it is sent the short way out, sideways")
	var hp := you.hp
	for k in int(SelvaStampede.WARN / 0.05) - 2:
		s._process(0.05)
	check(you.hp == hp and beater.is_alive(), "while the ground rumbles, nothing is hurt yet")
	check(s._birds.size() == 7 and s._birds.all(func(bird: BirdRig) -> bool: return is_instance_valid(bird) and bird.kind == "woodpigeon"),
		"wood pigeons burst up from the trees along the lane, pale against the night")
	var after := hp
	var hits := 0
	for k in int(SelvaStampede.LENGTH / SelvaStampede.SPEED / 0.05) + 20:
		s._process(0.05)
		if you.hp < after:
			hits += 1
			after = you.hp
	check(hits == 1 and you.hp < hp, "the herd tramples you, once, though all of it runs over you (%.0f taken)" % (hp - you.hp))
	check(not beater.is_alive() and beater.last_hitter == -1, "and the dead in its way, credited to nobody")
	for k in 40:
		s._process(0.1)
	await get_tree().process_frame
	check(not is_instance_valid(s) and isle.stampedes.is_empty() and not isle.ground_shunned(at), "then it is gone, and its lane with it")
	# The night sends them (the host), near the party.
	isle.director.elapsed = SelvaStampede.WARN
	isle.director._next_stampede = 0.0
	isle.director._tick_selvaria()
	check(isle.stampedes.size() == 1, "the night sends a stampede across the forest near the party")
	for st: SelvaStampede in isle.stampedes.duplicate():
		st.queue_free()
	await get_tree().process_frame
	isle.director._next_stampede = Director.STAMPEDE_FROM
	for z: Zombie in isle.zombies.duplicate():
		z.release()


## The Glowcap: shuffles up, swells and bursts; its spores light whoever they coat, players and enemies.
func _selva_glowcap(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["glowcap"]
	check(Icons.exists(def["icon"]) and def["maps"] == ["selvaria"] and Game.zombie_pool_plan().get("glowcap", 0) > 0
		and ZombieDefs.roams("glowcap", 60.0, "selvaria") and not ZombieDefs.roams("glowcap", 600.0, "fontanova") and not ZombieDefs.roams("glowcap", 600.0, "village"),
		"the Glowcap has its icon and roams Selvaria, and nowhere else")
	check(["glowcap_shuffle", "glowcap_swell", "glowcap_puff", "glowcap_burst", "glowcap_hurt", "glowcap_death"].all(func(s: String) -> bool: return Sfx.NAMES.has(s) and Net.SOUNDS.has(s) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % s)),
		"its shuffle, swell, puff, burst, hurt and death are heard on every phone")
	check(Net.ANIMS.has("m_swell") and Net.ANIMS.size() <= 63, "its swelling is seen on every phone")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	var you := isle.player
	you.dead = false
	you.spore_left = 0.0
	var at := Vector3(0, 0, 18)
	at.y = isle.ground_at(at)
	isle.spawn_zombie("glowcap", at)
	var g: Zombie = isle.zombies.back()
	var mind := g.mesenlla_mind as SelvaMind
	you.global_position = at + Vector3(0, 0, 6.0)
	mind.tick(g, you, you.global_position - g.position, 6.0, 0.05)
	check(mind.phase == "stalk" and not g.is_warning(), "further off, it shuffles after you like any of the dead")
	you.global_position = at + Vector3(0, 0, SelvaMind.SWELL_REACH - 0.5)
	var seals := isle.mist_seals.size()
	mind.tick(g, you, you.global_position - g.position, SelvaMind.SWELL_REACH - 0.5, 0.05)
	var burst: MistSeal = isle.mist_seals.back() if isle.mist_seals.size() > seals else null
	check(mind.phase == "swell" and g.is_warning() and g._current_anim == "m_swell" and burst != null and burst.style == MistSeal.Style.SPORE
		and is_equal_approx(burst.radius, SelvaMind.BURST_RADIUS), "close, it swells, a ring marked round it")
	if burst == null:
		return
	var b_at := at + Vector3(2.0, 0, 0)
	b_at.y = isle.ground_at(b_at)
	isle.spawn_zombie("selva_beater", b_at)
	var beater: Zombie = isle.zombies.back()
	var far_at := at + Vector3(30.0, 0, 0)
	far_at.y = isle.ground_at(far_at)
	isle.spawn_zombie("selva_beater", far_at)
	var far_beater: Zombie = isle.zombies.back()
	var plain := you.sight_factor()
	for k in int(SelvaMind.SWELL_TIME / 0.05) + 2:
		mind.tick(g, you, you.global_position - g.position, 2.0, 0.05)
	burst.strike()
	check(not g.is_alive() and g.last_hitter == -1, "then bursts, and nobody is credited with it")
	check(you.spore_left == SelvaMind.SPORE_TIME and you.is_lit() and you.sight_factor() > plain, "its spores coat you: you glow, and the dead see you from further away")
	check(beater.spore_left > 0.0 and beater._parts.any(func(m: MeshInstance3D) -> bool: return m.material_overlay != null) and far_beater.spore_left == 0.0,
		"and coat the dead in reach, who glow through the undergrowth; not those out of it")
	var th: Vector3 = isle.thickets[0]
	you.global_position = Vector3(th.x, isle.ground_at(Vector3(th.x, 0, th.y)), th.y)
	isle.selva_hunt._tick_player(you, 0.05)
	you.cover_broken_left = 0.0
	isle.selva_hunt._tick_player(you, 0.05)
	check(you.hidden_left == 0.0, "no thicket hides you while you glow")
	check(Net.pose_bytes(you)[41] & 2 != 0, "and every phone hears you glow")
	var a := Avatar.new(isle, 903, {"name": "Lit", "class": "infantry", "team": 0})
	isle.add_child(a)
	a.show_spores(true)
	check(a._spore_light.visible and a._spore_halo.visible, "where they see you glowing")
	a.queue_free()
	for k in int(SelvaMind.SPORE_TIME / 0.25) + 2:
		you._physics_step(0.25)
	you.cover_broken_left = 0.0 # (earlier checks' blows still give you away for a moment)
	isle.selva_hunt._tick_player(you, 0.05)
	check(you.spore_left == 0.0 and not you.is_lit() and you.hidden_left > 0.0, "until the glow wears off, and the thicket hides you again")
	# Struck, it puffs; not again at once; killed, it bursts all the same.
	isle.spawn_zombie("glowcap", at)
	g = isle.zombies.back()
	mind = g.mesenlla_mind as SelvaMind
	seals = isle.mist_seals.size()
	g.take_damage(5.0, Vector3.ZERO, 0.0, g.centre())
	var puff: MistSeal = isle.mist_seals.back() if isle.mist_seals.size() > seals else null
	check(puff != null and puff.style == MistSeal.Style.SPORE and is_equal_approx(puff.radius, SelvaMind.PUFF_RADIUS), "struck, it puffs a little cloud of spores")
	seals = isle.mist_seals.size()
	g.take_damage(5.0, Vector3.ZERO, 0.0, g.centre())
	check(isle.mist_seals.size() == seals, "but not at every blow")
	g.take_damage(g.hp + 1.0, Vector3.ZERO, 0.0, g.centre())
	var last: MistSeal = isle.mist_seals.back() if isle.mist_seals.size() > seals else null
	check(not g.is_alive() and last != null and is_equal_approx(last.radius, SelvaMind.BURST_RADIUS), "killed, it bursts all the same")
	beater.spore_glow(1.0)
	beater.release()
	isle.spawn_zombie("selva_beater", b_at)
	check((isle.zombies.back() as Zombie).spore_left == 0.0 and not (isle.zombies.back() as Zombie)._parts.any(func(m: MeshInstance3D) -> bool: return m.material_overlay != null), "a body back from the pool comes back clean")
	you.spore_coat(5.0)
	you.respawn(you.global_position)
	check(you.spore_left == 0.0 and you.hoisted_left == 0.0, "and so does a player who falls and rises again")
	for seal: MistSeal in isle.mist_seals.duplicate():
		seal.fizzle()
	for z: Zombie in isle.zombies.duplicate():
		z.release()


## The Springbough: set at its sites beside the trails; whoever steps in its noose is hung by an ankle until
## a friend's blow cuts them down, they struggle free, or it dies; fallen, it grows back unseen.
func _selva_springbough(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["springbough"]
	check(Icons.exists(def["icon"]) and def["maps"] == ["selvaria"] and def.get("rooted", false) and Game.zombie_pool_plan().get("springbough", 0) >= isle.springbough_spots.size(),
		"the Springbough has its icon, belongs to Selvaria, never walks, and there is one for every site")
	check(["springbough_creak", "springbough_snap", "springbough_lash", "springbough_hurt", "springbough_death"].all(func(s: String) -> bool: return Sfx.NAMES.has(s) and Net.SOUNDS.has(s) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % s)),
		"its creak, snap, lash, hurt and death are heard on every phone")
	check(Net.ANIMS.has("m_spring") and Net.ANIMS.has("m_reset") and Net.ANIMS.size() <= 63, "its springing and resetting are seen on every phone")
	check(isle.springbough_spots.size() >= 10, "snares are set along the trails (%d)" % isle.springbough_spots.size())
	var badly_set := 0
	for site: Transform3D in isle.springbough_spots:
		var loop := site.origin + site.basis.z * SelvaMind.LOOP_AHEAD
		var by_lodge := isle.sanctuary_spots.any(func(l: Dictionary) -> bool: return Vector2(l["at"].x - site.origin.x, l["at"].z - site.origin.z).length() < SelvaHunt.LODGE_REACH * 2.0)
		if isle.selva_hunt.in_thicket(loop) or by_lodge or not isle.grid.is_free(isle.grid.to_cell(loop)):
			badly_set += 1
	check(badly_set == 0, "every noose lies on open, walkable ground, never in a thicket or by a lodge")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	isle.director._snares.clear()
	isle.director.elapsed = 0.0
	isle.director.set_snares()
	var snares := isle.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "springbough")
	check(snares.size() == isle.springbough_spots.size(), "as the night begins, a Springbough is set at every site")
	var sb: Zombie = snares[0]
	var site0: Transform3D = isle.springbough_spots[int(sb.get_meta("snare_site"))]
	check(sb.global_basis.z.dot(site0.basis.z) > 0.99 and Vector2(sb.position.x - site0.origin.x, sb.position.z - site0.origin.z).length() < 0.1,
		"each in its place, its noose towards the trail")
	var mind := sb.mesenlla_mind as SelvaMind
	check(mind.phase == "set", "set, waiting")
	var you := isle.player
	you.dead = false
	you.guard_left = 0.0
	you._status_immune = 0.0
	var loop := SelvaMind.loop_at(sb)
	you.global_position = loop + sb.global_basis.x * 3.0
	sb._physics_process(0.05)
	check(mind.phase == "set" and you.hoisted_left == 0.0, "walking past, out of its noose, nothing happens")
	# In the noose.
	you.global_position = loop
	sb._physics_process(0.05)
	var seal: MistSeal = isle.mist_seals.back() if not isle.mist_seals.is_empty() else null
	check(mind.phase == "hold" and sb._current_anim == "m_spring" and seal != null and seal.style == MistSeal.Style.HOIST, "step in its noose and it springs")
	if seal == null:
		return
	seal.strike()
	var hang := sb.position + sb.global_basis.z * SelvaMind.HANG_AHEAD
	check(you.hoisted_left == SelvaMind.HOIST_TIME and is_equal_approx(you._hoist_at.y, isle.ground_at(hang) + SelvaMind.HANG_HIGH), "and hangs you by an ankle")
	check(StatusCatalog.TIMED.any(func(st: Dictionary) -> bool: return st["field"] == "hoisted_left"), "Hoisted, under your statuses")
	you.input_move = Vector2(0, -1)
	for k in 30:
		you._physics_step(1.0 / 30.0)
	you.input_move = Vector2.ZERO
	check(Vector2(you.global_position.x - hang.x, you.global_position.z - hang.z).length() < 0.4 and you.global_position.y > isle.ground_at(hang) + 0.5,
		"you cannot walk out of it: you swing where it hangs you")
	check(Net.pose_bytes(you)[41] == 1, "and every phone hears you are hung")
	var a := Avatar.new(isle, 902, {"name": "Hung", "class": "infantry", "team": 0})
	isle.add_child(a)
	a.show_hoisted(true)
	a._process(0.016)
	check(a._visual.basis.y.y < -0.5 and a._visual.position.y > 1.0, "where they see you upside down")
	a.show_hoisted(false)
	check(a._visual.basis.y.y > 0.5 and a._visual.position.y < 0.01, "and on your feet again once you are down")
	a.queue_free()
	# Your own blows do not cut the cord; a friend's do.
	sb.last_hitter = isle.peer_of(you)
	mind.on_hurt(sb)
	check(you.hoisted_left > 0.0 and mind.phase == "hold", "your own blows do not cut you down")
	sb.last_hitter = 987654
	mind.on_hurt(sb)
	check(you.hoisted_left == 0.0 and you._status_immune > 0.0 and mind.phase == "spent", "a friend's blow on it cuts you down")
	mind.left = 0.0
	sb._physics_process(0.05)
	check(mind.phase == "reset" and sb._current_anim == "m_reset", "spent, after a while it bends itself back down")
	mind.left = 0.0
	sb._physics_process(0.05)
	check(mind.phase == "set", "and is set again")
	# Alone, you struggle free.
	you._status_immune = 0.0
	you.global_position = loop
	sb._physics_process(0.05)
	(isle.mist_seals.back() as MistSeal).strike()
	for k in int(SelvaMind.HOIST_TIME * 30.0) + 2:
		you._physics_step(1.0 / 30.0)
	check(you.hoisted_left == 0.0, "alone, you struggle free in the end")
	# Its lash: a blow and a knock at whoever comes near; never at the one it holds.
	MistSeal.cast(sb, sb.position, SelvaMind.LASH_REACH, SelvaMind.LASH_TELL, 10.0, 0.0, MistSeal.Style.LASH)
	var lash: MistSeal = isle.mist_seals.back()
	you.global_position = sb.position + sb.global_basis.x * 2.0
	you.velocity = Vector3.ZERO
	you.guard_left = 0.0
	var hp := you.hp
	lash.strike()
	check(you.hp < hp and Vector2(you.velocity.x, you.velocity.z).length() > SelvaMind.LASH_KNOCK * 0.5, "its lash strikes and throws back whoever comes near")
	# Killed while it holds someone: they drop.
	you._status_immune = 0.0
	mind.phase = "set"
	mind.cooldown = 99.0
	you.global_position = loop
	sb._physics_process(0.05)
	(isle.mist_seals.back() as MistSeal).strike()
	check(you.hoisted_left > 0.0, "caught again")
	sb.take_damage(sb.hp + 1.0, Vector3.ZERO, 0.0, sb.centre())
	check(not sb.is_alive() and you.hoisted_left == 0.0, "and its death lets you drop")
	# It grows back, but never under anyone's eyes.
	var i := int(sb.get_meta("snare_site"))
	isle.director.set_snares()
	isle.director.elapsed += Director.SNARE_REGROW + 1.0
	var site: Transform3D = isle.springbough_spots[i]
	you.global_position = site.origin
	isle.director.set_snares()
	check(not isle.director._snares[i] is Zombie, "it does not grow back while someone stands by")
	you.global_position = site.origin + Vector3(Director.SNARE_UNSEEN + 10.0, 0, 0)
	isle.director.set_snares()
	check(isle.director._snares[i] is Zombie and (isle.director._snares[i] as Zombie).is_alive(), "but grows back unseen, in time")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	isle.director._snares.clear()


## Venadora's Beaters: a line raised out of the quarry's sight, walking at it together; whoever stands in
## front of one is driven on and out of cover; a fallen one's gap closes after a while.
func _selva_beaters(isle: World) -> void:
	var def: Dictionary = ZombieDefs.ALL["selva_beater"]
	check(Icons.exists(def["icon"]) and def["maps"] == ["selvaria"] and Game.zombie_pool_plan().has("selva_beater"), "the Beater has its icon and belongs to Selvaria")
	check(["beater_rattle", "beater_clatter", "beater_drive", "beater_hurt", "beater_death"].all(func(s: String) -> bool: return Sfx.NAMES.has(s) and Net.SOUNDS.has(s) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % s)),
		"its rattle, clatter, drive, hurt and death are heard on every phone")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	var you := isle.player
	you.dead = false
	var stand := Vector3(-30, 0, 52)
	you.global_position = Vector3(stand.x, isle.ground_at(stand), stand.z)
	isle.selva_hunt.quarry = isle.peer_of(you)
	isle.director.elapsed = 1.0
	isle.selva_hunt.kindle = 1.0 # (a kindled lodge, so that keeping away from it means something)
	var d := isle.director.raise_drive()
	check(d != null and d.places.size() == Director.LINE + (1 if Game.difficulty >= 2 else 0), "a line of Beaters is raised round the quarry")
	if d == null:
		return
	var hidden := true
	var near_lodge := false
	for z: Zombie in d.places:
		hidden = hidden and z.position.distance_to(you.global_position) >= Director.DRIVE_UNSEEN
		near_lodge = near_lodge or isle.selva_hunt.calm_at(z.position)
	check(hidden and not near_lodge, "far out in the forest, never by the lit lodge")
	var to_you := (you.global_position - d.centre) * Vector3(1, 0, 1)
	check(d.heading.dot(to_you.normalized()) > 0.95, "it faces the quarry")
	var before := d.centre.distance_to(you.global_position)
	for z: Zombie in d.places:
		z.global_position = d.place_of(z)
	for k in 60:
		d.advance(1.0 / 30.0)
		d._frame = -1
		for z: Zombie in d.places:
			z.global_position = d.place_of(z) # every one keeps its place
	check(d.centre.distance_to(you.global_position) < before - SelvaMind.MARCH * 1.5, "the line comes on at the quarry")
	var first: Zombie = d.places[0]
	var last: Zombie = d.places[d.places.size() - 1]
	var spread := Vector2(first.global_position.x - last.global_position.x, first.global_position.z - last.global_position.z).length()
	check(is_equal_approx(snappedf(spread, 0.01), snappedf(SelvaMind.SPACING * (d.places.size() - 1), 0.01)), "side by side, %s m apart" % SelvaMind.SPACING)
	# Someone standing in front of a Beater: it lifts its rattle, and the circle it marks drives them on.
	var b: Zombie = d.places[0]
	var mind := b.mesenlla_mind as SelvaMind
	mind.cooldown = 0.0
	you.global_position = b.position + d.heading * 1.5
	mind.tick(b, you, you.global_position - b.position, 1.5, 0.016)
	check(mind.phase == "rattle" and b.mesenlla_warning and b._current_anim == "Raise", "in front of a Beater, it lifts its rattle: the warning")
	var seal: MistSeal = isle.mist_seals.back() if not isle.mist_seals.is_empty() else null
	check(seal != null and seal.style == MistSeal.Style.DRIVE and is_equal_approx(seal.warning, SelvaMind.SHOVE_TELL), "and marks where it will drive")
	if seal:
		you.global_position = seal.position
		you.velocity = Vector3.ZERO
		you.cover_broken_left = 0.0
		seal.strike()
		check(you.velocity.dot(d.heading) > SelvaMind.SHOVE_KNOCK * 0.5 and you.cover_broken_left > 0.0, "whoever is in it is driven on ahead of the line, and out of cover")
	# A gap, and the line closing it.
	var lost: Zombie = d.places[1]
	lost.take_damage(lost.hp + 1.0, Vector3.ZERO, 0.0, lost.centre())
	var count := d.places.size()
	d.advance(0.016)
	d._frame = -1
	check(d.places.size() == count, "a fallen Beater leaves a gap")
	isle.now += SelvaMind.CLOSE_AFTER + 0.1
	d.advance(0.016)
	d._frame = -1
	check(d.places.size() == count - 1, "which the others close after a while")
	# Past its quarry, the line breaks up.
	d.centre = you.global_position + d.heading * (SelvaMind.DRIVE_PAST + 1.0)
	d.advance(0.016)
	check(d.done, "past its quarry, the line breaks up")
	for z: Zombie in isle.zombies.duplicate():
		z.release()
	isle.director.drives.clear()
	isle.selva_hunt.quarry = 0


## Fontanova's land: high ground you can reach, a Ravine that kills, nothing floating, a full island.
func _fonta_land(isle: World) -> void:
	var t := isle.terrain
	check(t.height(0, -88) > 30.0 and t.height(-94, -8) > 18.0 and t.height(-104, -22) > 25.0 and t.height(84, -8) > 17.0,
		"real heights: the Acropolis (%.0f m), the West Ridge, Kerys' Watch and the Holm Wood's height" % t.height(0, -88))
	for trip: Array in [[Vector3(0, 0, 70), Vector3(0, 0, -84), "the temple, up the Sacred Way"], [Vector3(0, 0, 70), Vector3(-46, 0, -2), "the village on the Ravine's rim"],
			[Vector3(0, 0, 70), Vector3(-94, 0, 6), "the West Ridge, over a bridge"], [Vector3(0, 0, 70), Vector3(60, 0, -24), "the Oracle's Grotto"]]:
		var way := isle.grid.route(trip[0], trip[1])
		check(way.size() > 1 and Vector2(way[-1].x - trip[1].x, way[-1].z - trip[1].z).length() < 4.0, "a way on foot from the Landing to %s" % trip[2])
	# The Ravine: deep, and a fall into it is death.
	var floor_at := Vector3.INF
	for z in range(-40, 30, 2):
		for x in range(-80, -40, 2):
			if t.in_chasm(x, z) and t.height(x, z) < Terrain.CHASM_DEATH - 1.0:
				floor_at = Vector3(x, t.height(x, z), z)
				break
		if floor_at != Vector3.INF:
			break
	check(floor_at != Vector3.INF and floor_at.y < Terrain.CHASM_DEATH, "the Ravine's floor lies deep below the rims (%.1f m)" % floor_at.y)
	var you := isle.player
	you.hp = you.max_hp()
	you.global_position = floor_at
	you._tick_sea(0.1)
	check(you.dead or you.hp <= 0.0, "falling into the Ravine kills you")
	if you.dead:
		you.respawn(Vector3(2, t.height(2, 64), 64))
	you.guard_left = 0.0
	if isle.spawn_zombie("thornback", floor_at + Vector3(0, 0.5, 0)):
		var z: Zombie = isle.zombies.back()
		z.position = floor_at
		z._physics_process(0.05)
		check(not z.is_alive(), "and kills whatever is knocked into it")
	# Nothing in the air: every tree's root is on the ground, every prop on the lowest ground under it.
	var adrift := 0
	for at: Vector3 in isle.tree_spots:
		if absf(at.y - t.height(at.x, at.z)) > 0.06:
			adrift += 1
	check(isle.tree_spots.size() >= 250 and adrift == 0, "%d trees, every one rooted in the ground (%d adrift)" % [isle.tree_spots.size(), adrift])
	var column := MapFonta.new()
	column.kind = "column"
	column.size = 4.0
	var on_slope := Transform3D(Basis.IDENTITY, Vector3(0, 0, 40))
	var base := MapBuilder.settle_static(t, on_slope, column)
	var half := column.footprint()
	var under := INF
	for i: float in [-1.0, 1.0]:
		for j: float in [-1.0, 1.0]:
			under = minf(under, t.height(on_slope.origin.x + half.x * i, on_slope.origin.z + half.y * j))
	check(base <= under + 0.001, "a column on a slope is set down on its lowest corner, never left hanging")
	column.free()
	# The flora: a carpet of grass, flowers and shrubs, the cliffs dressed in strata.
	var tufts := 0
	var carpets := 0
	for n in isle.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (n as MultiMeshInstance3D).multimesh
		if (n as MultiMeshInstance3D).material_override == FontaFlora.grass_material():
			carpets += 1
			tufts += mm.instance_count
	check(carpets > 50 and tufts > 20000, "a carpet of grass over the island (%d tufts)" % tufts)
	check(FontaFlora.FIELD_ZONES.size() >= 9 and FontaFlora.NOMINAL.size() >= 10, "%d kinds of tree, planted by %d parts of the island" % [FontaFlora.NOMINAL.size(), FontaFlora.FIELD_ZONES.size()])
	FontaFlora.set_wind(1.0, Vector3(0, 0, 1))
	check(is_equal_approx(float(FontaFlora.grass_material().get_shader_parameter("gust")), 1.0), "the grass bends in the wind too")
	FontaFlora.set_wind(0.0, Vector3(1, 0, 0.3))


## Fontanova's rites: the Oracle's braziers and sanctum, the waking altars, the rising sea, the blooms.
func _fonta_rites(isle: World) -> void:
	var rites := isle.fonta_rites
	check(rites != null and (isle.grotto_rites["braziers"] as Array).size() == 3 and isle.altar_spots.size() == 4, "the Oracle's Grotto has its three braziers, and each god an altar")
	var you := isle.player
	var gate := isle.grid.route(Vector3(60, 0, -24), (isle.grotto_rites["relic"] as Vector3))
	var shut := gate.size() < 2 or Vector2(gate[-1].x, gate[-1].z).distance_to(Vector2((isle.grotto_rites["relic"] as Vector3).x, (isle.grotto_rites["relic"] as Vector3).z)) > 3.0
	check(shut, "the sanctum is sealed at first")
	var pickups_before := isle.pickups.size()
	for i in 3:
		var at: Vector3 = (isle.grotto_rites["braziers"] as Array)[i]
		you.global_position = at + Vector3(0.5, 0, 0)
		rites._tick_braziers(FontaRites.BRAZIER_HOLD * 0.5)
		if i == 0:
			check(not rites.lit & 1, "a brazier takes a moment to light")
		rites._tick_braziers(FontaRites.BRAZIER_HOLD * 0.6)
	check(rites.lit == 7 and rites.door_open, "light all three braziers and the sanctum's door opens")
	var flames: Array = rites._braziers.map(func(b: Dictionary) -> MeshInstance3D: return b["fire"])
	check(flames.all(func(f: MeshInstance3D) -> bool: return f.visible and f.mesh == WorldLight.brazier_mesh() and (f.get_meta("halo") as Node3D).visible and (not f.has_meta("sparks") or (f.get_meta("sparks") as CPUParticles3D).emitting)),
		"each burns with living tongues of fire, a halo and sparks, as Port Vael's braziers do")
	var pickups_after := isle.pickups.size()
	check(pickups_after >= pickups_before + 2, "inside: a rare weapon and the Oracle's Eye")
	# The Oracle's Eye: harder blows, and the enemies near you shown.
	var dmg := you.damage_multiplier()
	you.activate_power(PowerDefs.EYE)
	check(is_equal_approx(you.damage_multiplier(), dmg * PowerDefs.EYE_DAMAGE), "the Oracle's Eye: blows %d%% harder" % int(round((PowerDefs.EYE_DAMAGE - 1.0) * 100.0)))
	check(PowerDefs.relic_banner(PowerDefs.EYE).contains("Oracle's Eye") and not PowerDefs.relic_banner(PowerDefs.EYE).contains("Crown") and you.skin_bits() & 2 == 0, "taken up, it says what it is and what it does, not the Sunken Crown's words")
	you._tick_powers(600.0)
	check(you.has_power(PowerDefs.EYE), "carried for as long as you stand")
	var eyes := func() -> int: return isle.pickups.filter(func(k: Pickup) -> bool: return is_instance_valid(k) and k.item_id == PowerDefs.EYE).size()
	var lying: int = eyes.call()
	var at_eye := you.global_position
	you._kill()
	check(not you.has_power(PowerDefs.EYE) and eyes.call() == lying, "fall, and it is lost for good: not on you, not on the ground")
	you.respawn(at_eye)
	check(not you.has_power(PowerDefs.EYE), "and it does not come back with you")
	you.guard_left = 0.0 # a fresh respawn's moment of safety, run out (physics is off here)
	# The altars wake one at a time.
	check(FontaRites.awake_at(FontaRites.ALTAR_FIRST - 1.0).x == 0 and int(FontaRites.awake_at(FontaRites.ALTAR_FIRST + 1.0).x) == FontaRites.ALTAR_ORDER[0], "the first altar wakes after %d s" % int(FontaRites.ALTAR_FIRST))
	check(FontaRites.awake_at(FontaRites.ALTAR_FIRST + FontaRites.ALTAR_AWAKE + 1.0).x == 0 and int(FontaRites.awake_at(FontaRites.ALTAR_FIRST + FontaRites.ALTAR_EVERY + 1.0).x) == FontaRites.ALTAR_ORDER[1], "sleeps after %d s, and the next wakes %d s after the first" % [int(FontaRites.ALTAR_AWAKE), int(FontaRites.ALTAR_EVERY)])
	isle.director.elapsed = FontaRites.ALTAR_FIRST + 1.0
	for z: Zombie in isle.zombies.duplicate(): z.release()
	rites._tick_altars(0.0)
	for z: Zombie in isle.zombies.duplicate(): z.release()
	var god := rites.altar_god
	var altar := rites._altar_at(god)
	check(god == FontaRites.ALTAR_ORDER[0] and altar != Vector3.INF, "%s's altar is awake" % FontaRites.GOD_NAMES.get(god, "?"))
	you.global_position = altar + Vector3(1, 0, 0)
	rites._tick_altars(FontaRites.ALTAR_HOLD * 0.5)
	check(rites.claims == 0, "it has to be held")
	rites._bless_claimed() # (every frame, as the altar burns, it notes whose it is)
	rites._tick_altars(FontaRites.ALTAR_HOLD * 0.6)
	rites._bless_claimed()
	check(rites.claims == 1 and you._buffs.has("god_ilyria_melee_damage"), "held for %d s, Ilyria blesses whoever stands there: blows %d%% harder" % [int(FontaRites.ALTAR_HOLD), int(Player.GOD_DAMAGE * 100.0)])
	check(isle.director.banner.contains("Ilyria's blessing is yours now") and isle.director.banner.contains(Player.god_gift(2)), "and says so at once, with what it gives and for how long")
	check(Player.god_gift(1).contains("%d now" % int(Player.GOD_HEAL)) and Player.god_gift(1).contains("%d health/s" % int(Player.GOD_REGEN)) and Player.god_gift(3).contains("%d%% speed" % roundi(Player.GOD_SPEED * 100.0))
		and Player.god_gift(4).contains("%d%% ranged damage" % roundi(Player.GOD_AIM * 100.0)) and [1, 2, 3, 4].all(func(g: int) -> bool: return Player.god_gift(g).contains("%d s" % int(Player.BLESSING_TIME["god_%d" % g]))), "each god's blessing in its own words, with its numbers")
	for key: String in you._buffs.keys():
		if key.begins_with("god_"):
			you._buffs.erase(key)
	# The sea rises, three times a night, and goes down again.
	check(FontaRites.tide_at(FontaRites.TIDES[0] - 1.0) == 0.0 and is_equal_approx(FontaRites.tide_at(FontaRites.TIDES[0] + FontaRites.TIDE_RAMP + 1.0), FontaRites.TIDE_RISE), "at %d s the sea rises %.1f m" % [int(FontaRites.TIDES[0]), FontaRites.TIDE_RISE])
	check(FontaRites.tide_at(FontaRites.TIDES[0] + FontaRites.TIDE_HIGH + FontaRites.TIDE_RAMP + 1.0) == 0.0 and FontaRites.TIDES.size() == 3, "and falls again after %d s, three times a night" % int(FontaRites.TIDE_HIGH))
	isle.director.elapsed = FontaRites.TIDES[0] + FontaRites.TIDE_RAMP + 1.0
	rites._tick_tide()
	var beach := Vector3(4, 0, 80)
	check(isle.isle_sea.slow_at(beach) < 1.0 or isle.terrain.height(beach.x, beach.z) < Terrain.ISLE_SEA_Y + FontaRites.TIDE_RISE, "the high sea covers the beach")
	# The blooms.
	check(FontaRites.bloom_at(FontaRites.BLOOM_FIRST - 1.0).x < 0 and FontaRites.bloom_at(FontaRites.BLOOM_FIRST + 1.0).z == 1 and FontaRites.bloom_at(FontaRites.BLOOM_FIRST + FontaRites.BLOOM_WARN + 1.0).z == 2,
		"violet buds break through after %d s, and open %d s later" % [int(FontaRites.BLOOM_FIRST), int(FontaRites.BLOOM_WARN)])
	isle.director.elapsed = FontaRites.BLOOM_FIRST + FontaRites.BLOOM_WARN + 1.0
	rites._tick_blooms(0.0)
	check(rites._bloom != null and rites._bloom_at != Vector3.INF and rites.in_bloom(rites._bloom_at), "they open at %s" % FontaRites.BLOOM_PLACES[FontaRites.bloom_at(isle.director.elapsed).y])
	you.hp = you.max_hp()
	you.global_position = rites._bloom_at
	rites._hurt_tick = 0.0
	rites._tick_blooms(0.6)
	check(you.hp < you.max_hp() and you.poison_left > 0.0, "standing in them poisons and hurts you")
	you.global_position = rites._bloom_at + Vector3(FontaRites.BLOOM_RADIUS + 2.0, 0, 0)
	check(not rites.in_bloom(you.global_position), "step out of the ring and you are clear")
	isle.director.elapsed = 0.0
	rites._tick_tide()
	rites._tick_blooms(0.0)
	you.hp = you.max_hp()
	you.poison_left = 0.0
	# Royal Jelly, from a broken hive.
	you.hp = 10.0
	you._rage_cd = 9.0
	you.royal_jelly()
	check(is_equal_approx(you.hp, you.max_hp()) and you._rage_cd == 0.0 and you._buffs.has("royal_jelly_melee_rate"), "Royal Jelly: full health, every ability ready, and %d%% quicker for %d s" % [int(PowerDefs.JELLY_RATE * 100.0), int(PowerDefs.JELLY_TIME)])
	you._buffs.erase("royal_jelly_melee_rate")
	you._buffs.erase("royal_jelly_spell_rate")


## The cult of Al'quimelea: who they are, how they are dressed, what each of them does, the night's
## processions and riders.
func _fonta_cult(isle: World) -> void:
	var you := isle.player
	var at := Vector3(0, isle.ground_at(Vector3(0, 0, 30)), 30)
	var ready_you := func() -> void:
		you.position = at
		you.hp = you.max_hp()
		you.guard_left = 0.0
		you.poison_left = 0.0
		you.slowed_left = 0.0
		you.frozen_left = 0.0
		you.velocity = Vector3.ZERO
		you._status_immune = 0.0
	var drop_seals := func() -> void:
		for seal: MistSeal in isle.mist_seals.duplicate(): seal.queue_free()
	for z: Zombie in isle.zombies.duplicate(): z.release()
	drop_seals.call()
	await frames(1)
	# Some Worshippers carry a hunting bow, and put the sickle away for it; it shoots from afar.
	var archers := 0
	var sicklers := 0
	for i in 24:
		isle.spawn_zombie("cult_worshipper", at + Vector3(i % 6 * 2.0 - 5.0, 0, -12.0 - int(i / 6) * 2.0))
		var w: Zombie = isle.zombies.back()
		var sickle: MeshInstance3D = w._parts.filter(func(m: MeshInstance3D) -> bool: return m.has_meta("cult_held")).front()
		if w.weapon_id == "bow":
			archers += 1
			check(not sickle.visible and w._hand_mesh != null and w._attack_style() == "ranged" and w._ranged_reach() > 20.0, "a Worshipper with a bow holds it, not its sickle, and shoots from %.0f m" % w._ranged_reach())
			w.net_weapon("")
			check(sickle.visible, "told by the host it carries its sickle after all, it shows the sickle again")
		else:
			sicklers += 1
			check(w.weapon_id == "" and sickle.visible and w._attack_style() == "melee", "the rest come at you with the sickle")
		w.release()
	check(archers > 0 and sicklers > archers, "about one in four carries a bow (%d of 24)" % archers)
	await frames(1)
	# A staff or a spear is swung head first, never jabbed butt first with its head behind.
	for id: String in ["cult_priest", "cult_guardian", "hierophant", "polemarch"]:
		isle.spawn_zombie(id, at + Vector3(0, 0, -12))
		var c: Zombie = isle.zombies.back()
		c.set_physics_process(false)
		# (What it holds is skinned to its hand with the rest of its gear: RigFuse.)
		var hand := c._skeleton.find_bone("handslot.r")
		c._current_anim = ""
		c._play(c._blow_anim(), 1.0, 0.0)
		var ahead := -1.0
		for f: float in [0.3, 0.4, 0.5]:
			c._anim.seek(c._anim.current_animation_length * f, true)
			await frames(1)
			ahead = maxf(ahead, (c.global_transform.basis.inverse() * (c._skeleton.global_transform * c._skeleton.get_bone_global_pose(hand)).basis.y.normalized()).z)
		check(c._blow_anim() != "Unarmed_Melee_Attack_Punch_A" and ahead > 0.4, "%s swings what it holds head first at you (%.1f ahead)" % [id, ahead])
		c.release()
	await frames(1)
	# Backing off from you with a wall behind it: it goes round, along the wall, and does not walk into
	# it; boxed in, it stands its ground.
	ready_you.call()
	var path_grid := isle.grid
	var by_wall := at + Vector3(0, 0, -6)
	isle.spawn_zombie("cult_priest", by_wall)
	var backer: Zombie = isle.zombies.back()
	backer.set_physics_process(false)
	backer.position = by_wall
	var shut: Array[Vector2i] = []
	var wall := func(cells: Array) -> void:
		for c: Vector2i in cells:
			if path_grid.is_free(c):
				path_grid.shut(c, true)
				shut.append(c)
	var behind := path_grid.to_cell(by_wall + Vector3(0, 0, -1.2))
	var row: Array = []
	for dx in range(-12, 13): row.append(behind + Vector2i(dx, 0))
	wall.call(row)
	var backing := backer.mesenlla_mind as VaelMind
	var start := backer.position
	for i in 40:
		var to := you.global_position - backer.position
		backing._keep(backer, to, Vector2(to.x, to.z).length(), CultMind.PRIEST_RANGE, 1.0 / 30.0, you)
	var moved := Vector2(backer.position.x - start.x, backer.position.z - start.z)
	check(absf(moved.x) > 1.0 and path_grid.is_free(path_grid.to_cell(backer.position)), "a backer backing into a wall goes along it instead (%.1f m aside)" % moved.x)
	backer.position = by_wall
	var box: Array = []
	for dx in range(-12, 13):
		for dz in range(-12, 0): box.append(path_grid.to_cell(by_wall) + Vector2i(dx, dz))
		for dz in range(1, 13): box.append(path_grid.to_cell(by_wall) + Vector2i(dx, dz) if absi(dx) > 1 else path_grid.to_cell(by_wall) + Vector2i(12, 12))
	wall.call(box)
	for c: Vector2i in [path_grid.to_cell(by_wall) + Vector2i(-1, 0), path_grid.to_cell(by_wall) + Vector2i(1, 0)]: wall.call([c])
	start = backer.position
	for i in 20:
		var to := you.global_position - backer.position
		backing._keep(backer, to, Vector2(to.x, to.z).length(), CultMind.PRIEST_RANGE, 1.0 / 30.0, you)
	check(Vector2(backer.position.x - start.x, backer.position.z - start.z).length() < 0.2, "and cornered, it stands its ground")
	for c in shut: path_grid.shut(c, false)
	backer.release()
	await frames(1)
	for id: String in CultMind.CULT:
		var d: Dictionary = ZombieDefs.ALL[id]
		check(d["maps"].has("fontanova") and SpawnRules.is_archipelago(d) and CodexPanel.enemy_group(id) == 8 and Icons.exists(id) and str(d.get("lore", "")).length() > 60 and CultMind.handles(id), id + ": of Fontanova's cult, in the Codex with its icon, lore and mind")
		for table: Dictionary in [Zombie.MESENLLA_VOICES, Zombie.MESENLLA_HURT, Zombie.MESENLLA_DEATHS]:
			var sound: String = table.get(id, "")
			check(sound != "" and Sfx.NAMES.has(sound) and Net.SOUNDS.has(sound) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % sound), "%s has its own voice (%s)" % [id, sound])
		# Dressed piece by piece on the body's bones: robes and sleeves move with the limbs.
		ready_you.call()
		check(isle.spawn_zombie(id, at + Vector3(0, 0, -10)), id + " spawns")
		var z: Zombie = isle.zombies.back()
		var bones := {}
		for n in z._visual.find_children("*", "BoneAttachment3D", true, false):
			bones[(n as BoneAttachment3D).bone_name] = true
		for piece in z._parts: # (what hung from the bones is one mesh skinned to them: RigFuse)
			if piece.name.begins_with("Worn"):
				for i in piece.skin.get_bind_count():
					bones[str(piece.skin.get_bind_name(i))] = true
		var limbs := bones.keys().filter(func(b: String) -> bool: return b.begins_with("upper") or b.begins_with("lower"))
		check(bones.has("head") and bones.has("chest") and bones.has("hips") and limbs.size() >= 4, "%s wears its gear on its head, chest, hips and %d limbs" % [id, limbs.size()])
		z.release()
	# The worshippers: when one falls the others near it take up the cry.
	for i in 2:
		isle.spawn_zombie("cult_worshipper", at + Vector3(i * 2.0, 0, -12))
	var first: Zombie = isle.zombies[-2]
	var second: Zombie = isle.zombies[-1]
	first.take_damage(first.hp + 100.0, Vector3.ZERO, 0.0, first.centre())
	check(second.haste_left >= CultMind.FERVOUR_TIME - 0.01, "a Worshipper falls: those within %d m hurry on for %d s" % [int(CultMind.FERVOUR_REACH), int(CultMind.FERVOUR_TIME)])
	for z: Zombie in isle.zombies.duplicate(): z.release()
	await frames(1)
	# The priest: a tell, a flask thrown where you will be, poison and a slow where it bursts.
	ready_you.call()
	isle.spawn_zombie("cult_priest", at + Vector3(0, 0, -12))
	var priest: Zombie = isle.zombies.back()
	priest.set_physics_process(false)
	priest._sees = true
	var mind := priest.mesenlla_mind as CultMind
	mind.cooldown = 0.0
	mind.cooldown_b = 99.0
	mind.tick(priest, you, Vector3.ZERO, 12.0, 0.01)
	check(mind.phase == "throw" and priest.is_warning() and isle.mist_seals.size() == 1 and isle.mist_seals[0].style == MistSeal.Style.ELIXIR, "a Priest draws back and throws a flask of elixir")
	var flask: MistSeal = isle.mist_seals[0]
	flask.set_physics_process(false)
	you.position = flask.position
	var hp := you.hp
	flask.strike()
	check(you.hp < hp and is_equal_approx(you.poison_left, CultMind.ELIXIR_POISON) and you.slowed_left >= CultMind.ELIXIR_SLOW - 0.01, "where it bursts: poisoned %d s and slowed %d s" % [int(CultMind.ELIXIR_POISON), int(CultMind.ELIXIR_SLOW)])
	drop_seals.call()
	# And it anoints the hurt: a third of their health back, and haste.
	mind.phase = ""
	priest._current_anim = ""
	isle.spawn_zombie("thornback", at + Vector3(3, 0, -12))
	var hurt: Zombie = isle.zombies.back()
	hurt.hp = hurt.max_hp * 0.3
	mind.cooldown_b = 0.0
	mind.cooldown = 99.0
	mind.tick(priest, you, Vector3.ZERO, 12.0, 0.01)
	check(mind.phase == "anoint" and priest.is_warning(), "a Priest raises its staff over a hurt creature")
	mind.tick(priest, you, Vector3.ZERO, 12.0, CultMind.ANOINT_TELL + 0.01)
	check(is_equal_approx(hurt.hp, hurt.max_hp * (0.3 + CultMind.ANOINT_HEAL)) and hurt.haste_left >= CultMind.ANOINT_HASTE - 0.01, "and anoints it: a third of its health back, and %d s of haste" % int(CultMind.ANOINT_HASTE))
	for z: Zombie in isle.zombies.duplicate(): z.release()
	await frames(1)
	# The guardian: braces behind its shield, then rushes and bashes you down.
	ready_you.call()
	isle.spawn_zombie("cult_guardian", at + Vector3(0, 0, -6))
	var guard: Zombie = isle.zombies.back()
	guard.set_physics_process(false)
	guard._sees = true
	var gm := guard.mesenlla_mind as CultMind
	gm.cooldown = 0.0
	gm.tick(guard, you, Vector3.ZERO, 6.0, 0.01)
	check(gm.phase == "brace" and guard.is_warning(), "a Guardian braces behind its shield before it rushes")
	gm.tick(guard, you, Vector3.ZERO, 6.0, CultMind.RUSH_TELL + 0.01)
	for i in 60:
		if gm.phase != "rush" or isle.mist_seals.size() > 0:
			break
		gm.tick(guard, you, Vector3.ZERO, guard.position.distance_to(you.position), 1.0 / 30.0)
	check(isle.mist_seals.size() == 1 and isle.mist_seals[0].style == MistSeal.Style.BASH, "then rushes, and its shield meets you")
	if isle.mist_seals.size() == 1:
		hp = you.hp
		(isle.mist_seals[0] as MistSeal).strike()
		check(you.hp < hp and you.frozen_left >= CultMind.BASH_STUN - 0.01, "stunned %.1f s by the bash" % CultMind.BASH_STUN)
	drop_seals.call()
	for z: Zombie in isle.zombies.duplicate(): z.release()
	await frames(1)
	# The Ostrich Guardian: on its bird until the bird is brought down, then on foot behind its shield.
	ready_you.call()
	isle.spawn_zombie("ostrich_rider", at + Vector3(0, 0, -14))
	var rider: Zombie = isle.zombies.back()
	rider.set_physics_process(false)
	check(rider._mounted and rider._horse_node != null and rider._horse_node.visible, "an Ostrich Guardian rides its war-bird")
	check(rider._horse_node.scale.x < rider._scale * 1.0 and rider._horse_node.scale.x > rider._scale * 0.9, "a bird of a rider's own size, not a giant")
	rider.take_damage(rider.max_hp * 0.65, Vector3.ZERO, 0.0, rider.centre())
	check(not rider._mounted and rider.is_alive(), "below 40%: the bird goes down, the Guardian fights on")
	var mount := rider._horse_node
	var t := 0.0
	var saw_down := false
	while rider._mount_fall > 0.0 and t < 5.0:
		rider._tick_mount_fall(1.0 / 30.0)
		t += 1.0 / 30.0
		saw_down = saw_down or mount.has_meta("did_thud")
	check(saw_down and absf(t - FontaModels.MOUNT_FALL_TIME) < 0.1 and not mount.visible, "the bird dies as a battle ostrich does, over %.1f s, and is gone" % FontaModels.MOUNT_FALL_TIME)
	check((mount.get_node("Rig") as Node3D).position.is_equal_approx(Vector3(0, 1.25, 0)) or not mount.has_meta("did_thud"), "and stands ready again for the next rider")
	for z: Zombie in isle.zombies.duplicate(): z.release()
	await frames(1)
	# The cult's great ones.
	for id: String in CultMind.GREAT:
		var d: Dictionary = ZombieDefs.ALL[id]
		check(d.get("miniboss", false) and CodexPanel.enemy_group(id) == 8 and Icons.exists(id) and CultMind.handles(id) and str(d.get("first_words", "")) != "" and str(d.get("last_words", "")) != "", id + ": a miniboss of the cult, with its icon, words and mind")
		for table: Dictionary in [Zombie.MESENLLA_VOICES, Zombie.MESENLLA_HURT, Zombie.MESENLLA_DEATHS]:
			check(Sfx.NAMES.has(table.get(id, "")) and Net.SOUNDS.has(table.get(id, "")), "%s has its own voice (%s)" % [id, table.get(id, "")])
	ready_you.call()
	isle.spawn_zombie("hierophant", at + Vector3(0, 0, -11))
	var hiero: Zombie = isle.zombies.back()
	hiero.set_physics_process(false)
	hiero._sees = true
	var hm := hiero.mesenlla_mind as CultMind
	hm.cooldown = 0.0
	hm.cooldown_b = 99.0
	hm.tick(hiero, you, Vector3.ZERO, 11.0, 0.01)
	check(hm.phase == "fan" and hiero.is_warning() and isle.mist_seals.size() == 3 and isle.mist_seals.all(func(m: MistSeal) -> bool: return m.style == MistSeal.Style.ELIXIR), "the Hierophant throws three flasks at once")
	var spread := (isle.mist_seals[0] as MistSeal).position.distance_to((isle.mist_seals[2] as MistSeal).position)
	check(absf(spread - CultMind.FAN_SPREAD * 2.0) < 0.6, "one where you are going and one %.1f m to either side" % CultMind.FAN_SPREAD)
	drop_seals.call()
	hm.phase = ""
	hiero._current_anim = ""
	hiero.mesenlla_warning = false
	# Below half health, the elixir of change.
	for i in 2:
		isle.spawn_zombie("cult_worshipper", hiero.position + Vector3(3.0 + i * 1.5, 0, 0))
	hiero.hp = hiero.max_hp * 0.4
	hm.cooldown_b = 0.0
	hm.cooldown = 99.0
	hm.tick(hiero, you, Vector3.ZERO, 11.0, 0.01)
	check(hm.phase == "rite" and hiero.is_warning(), "below half health it raises its staff to pour the elixir of change")
	hm.tick(hiero, you, Vector3.ZERO, 11.0, CultMind.RITE_TELL + 0.01)
	check(isle.count_type("cult_worshipper") == 0 and isle.count_type("battle_ostrich") + isle.count_type("thornback") == CultMind.RITE_COUNT, "and the Worshippers near it become mutants")
	hm.cooldown_b = 0.0
	hm.tick(hiero, you, Vector3.ZERO, 11.0, 0.01)
	hm.tick(hiero, you, Vector3.ZERO, 11.0, CultMind.RITE_TELL + 0.01)
	check(isle.count_type("cult_worshipper") == CultMind.RITE_COUNT, "with none near, it calls %d down to it" % CultMind.RITE_COUNT)
	for z: Zombie in isle.zombies.duplicate(): z.release()
	await frames(1)
	# The Polemarch: behind its tower shield, a sweep close in, a charge further off, its Guardians called.
	ready_you.call()
	isle.spawn_zombie("polemarch", at + Vector3(0, 0, -3))
	var pole: Zombie = isle.zombies.back()
	pole.set_physics_process(false)
	pole._sees = true
	pole.rotation.y = 0.0 # facing +Z, toward you
	var full := pole.hp
	pole.take_damage(100.0, Vector3(0, 0, -1), 0.0, pole.centre())
	check(is_equal_approx(full - pole.hp, 100.0 * float(ZombieDefs.ALL["polemarch"]["shield_cut"])), "a blow from the front: only a quarter gets past the tower shield")
	full = pole.hp
	pole.take_damage(100.0, Vector3(0, 0, 1), 0.0, pole.centre())
	check(is_equal_approx(full - pole.hp, 100.0), "from behind, all of it")
	var pm := pole.mesenlla_mind as CultMind
	pm.cooldown = 99.0
	pm.cooldown_b = 0.0
	pm.tick(pole, you, Vector3.ZERO, 3.0, 0.01)
	check(pm.phase == "sweep" and pole.is_warning() and isle.mist_seals.size() == 1 and isle.mist_seals[0].style == MistSeal.Style.SWEEP, "close in, it draws back its spear to sweep")
	var sweep: MistSeal = isle.mist_seals[0]
	sweep.set_physics_process(false)
	you.position = sweep.position
	hp = you.hp
	sweep.strike()
	check(you.hp < hp and you.frozen_left >= CultMind.SPEAR_STUN - 0.01, "caught by the sweep: thrown back and stunned %d s" % int(CultMind.SPEAR_STUN))
	drop_seals.call()
	pm.phase = ""
	ready_you.call()
	pole.hp = pole.max_hp * 0.55
	pm.tick(pole, you, Vector3.ZERO, 3.0, 0.01)
	check(pm.phase == "call", "at %d%% it calls its Guardians" % int(CultMind.PHALANX[0] * 100.0))
	pm.tick(pole, you, Vector3.ZERO, 3.0, 1.3)
	check(isle.count_type("cult_guardian") == CultMind.PHALANX_COUNT, "and %d come to its sides" % CultMind.PHALANX_COUNT)
	for z: Zombie in isle.zombies.duplicate(): z.release()
	drop_seals.call()
	await frames(1)
	# Each comes once in the night, at its hour, at its place.
	isle.director._court_came.clear()
	isle.director.elapsed = Director.HIEROPHANT_AT + 0.1
	isle.director._next_procession = INF
	isle.director._next_ostrich_rider = INF
	isle.director._tick_cult()
	check(isle.count_type("hierophant") == 1, "at %d:%02d the Hierophant comes" % [int(Director.HIEROPHANT_AT) / 60, int(Director.HIEROPHANT_AT) % 60])
	isle.director.elapsed = Director.POLEMARCH_AT + 0.1
	isle.director._tick_cult()
	isle.director._tick_cult()
	check(isle.count_type("polemarch") == 1 and isle.count_type("hierophant") == 1, "at %d:%02d the Polemarch; each of them once" % [int(Director.POLEMARCH_AT) / 60, int(Director.POLEMARCH_AT) % 60])
	for z: Zombie in isle.zombies.duplicate(): z.release()
	isle.director._court_came.clear()
	# The Ravine's floor is shut to paths: nothing is led down into it.
	var floor_cell := Vector3.INF
	for zz in range(-40, 30, 2):
		if isle.terrain.in_chasm(-64, zz) and not isle.terrain.on_deck(-64, zz) and isle.terrain.ground_height(-64, zz) < Terrain.CHASM_DEATH:
			floor_cell = Vector3(-64, 0, zz)
			break
	check(floor_cell != Vector3.INF and isle.grid.astar.is_point_solid(isle.grid.to_cell(floor_cell)), "the Ravine's floor is shut to paths")
	# The night: processions from 2:00, riders from 7:00, out of sight of everyone.
	var director := isle.director
	you.position = at
	director.elapsed = Director.PROCESSION_FROM + 0.1
	director._next_procession = Director.PROCESSION_FROM
	director._next_ostrich_rider = INF
	director._tick_cult()
	check(isle.count_type("cult_worshipper") == int(ZombieDefs.ALL["cult_worshipper"]["pack"]), "from %d:%02d a procession of %d Worshippers comes" % [int(Director.PROCESSION_FROM) / 60, int(Director.PROCESSION_FROM) % 60, int(ZombieDefs.ALL["cult_worshipper"]["pack"])])
	var near := INF
	for z: Zombie in isle.zombies:
		near = minf(near, z.position.distance_to(you.position))
	check(near > Director.CULT_HIDDEN, "out of your sight (%.0f m away)" % near)
	director.elapsed = Director.RIDERS_FROM + 0.1
	director._next_ostrich_rider = Director.RIDERS_FROM
	director._next_procession = INF
	director._tick_cult()
	check(isle.count_type("ostrich_rider") == 1, "from %d:%02d Guardians ride out on their birds" % [int(Director.RIDERS_FROM) / 60, int(Director.RIDERS_FROM) % 60])
	for z: Zombie in isle.zombies.duplicate(): z.release()
	director.elapsed = 0.0
	director._next_procession = Director.PROCESSION_FROM
	director._next_ostrich_rider = Director.RIDERS_FROM
	ready_you.call()


## Al'quimelea, the end of Fontanova's night: it comes down from its temple at 11:00, keeps its distance
## floating over everything, tells each of its four arts before it lands, broods twice, and dawn waits for it.
func _fonta_god(isle: World) -> void:
	var you := isle.player
	var d := isle.director
	var at := Vector3(0, isle.ground_at(Vector3(0, 0, 30)), 30)
	var ready_you := func() -> void:
		you.position = at
		you.hp = you.max_hp()
		you.guard_left = 0.0
		you.poison_left = 0.0
		you.slowed_left = 0.0
		you.frozen_left = 0.0
		you.rooted_left = 0.0
		you.burn_time = 0.0
		you.velocity = Vector3.ZERO
		you._status_immune = 0.0
	var drop_seals := func() -> void:
		for seal: MistSeal in isle.mist_seals.duplicate(): seal.queue_free()
	for z: Zombie in isle.zombies.duplicate(): z.release()
	drop_seals.call()
	await frames(1)
	var id := Director.ALQUIMELEA
	var def: Dictionary = ZombieDefs.ALL[id]
	check(def.get("god_boss", false) and def["maps"] == ["fontanova"] and GodMind.handles(id) and Icons.exists(id) and Director.BOSS_CARDS.has(id)
		and Game.zombie_pool_plan().has(id) and str(def.get("lore", "")).length() > 80 and str(def.get("first_words", "")) != "" and str(def.get("last_words", "")) != "",
		"Al'quimelea is Fontanova's god, with its card, icon, lore, words and mind")
	for sound: String in ["alq_voice", "alq_roar", "alq_hurt", "alq_death", "alq_shatter", "alq_gather", "alq_nova", "alq_change", "alq_shard", "alq_lance", "boss_bells_alquimelea"]:
		check(Sfx.NAMES.has(sound) and Net.SOUNDS.has(sound) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % sound), "%s sound" % sound)
	# Dawn waits for it, and it comes at 11:00 from the temple's court.
	check(d.requires_regent(), "on Fontanova, dawn waits for the god")
	d._mist_boss_spawned = false
	d._mist_boss_defeated = false
	d.elapsed = Director.ALQ_AT - 1.0
	d._tick_mist_boss()
	check(isle.count_type(id) == 0, "not before %d:%02d" % [int(Director.ALQ_AT) / 60, int(Director.ALQ_AT) % 60])
	d.elapsed = Director.ALQ_AT + 0.1
	d._tick_mist_boss()
	d._tick_mist_boss()
	check(isle.count_type(id) == 1 and d._mist_boss_spawned, "at %d:%02d it comes down, once" % [int(Director.ALQ_AT) / 60, int(Director.ALQ_AT) % 60])
	var god: Zombie = isle.zombies.filter(func(z: Zombie) -> bool: return z.type_id == id).front()
	check(Vector2(god.position.x - Director.ALQ_FROM.x, god.position.z - Director.ALQ_FROM.z).length() < 6.0, "from the temple's court on the Acropolis")
	check(god.is_boss() and god._visual.get_node_or_null("Rig/Body/Crucible") != null and god._visual.get_node_or_null("Rig/Head/Halo") != null and god._visual.get_node_or_null("Pour") != null,
		"a boss with its crucible, its halo of flasks and the elixir it floats on")
	d.elapsed = d.match_length() + 5.0
	check(d.dawn_amount() < 0.5, "past the night's end, while it lives: no dawn")
	god.set_physics_process(false)
	god._sees = true
	var mind := god.mesenlla_mind as GodMind
	# It rises first; nothing lands while it does.
	ready_you.call()
	god.position = Vector3(at.x, isle.ground_at(at + Vector3(0, 0, -14)), at.z - 14.0)
	mind.tick(god, you, Vector3.ZERO, 14.0, 0.01)
	check(mind.phase == "rise" and isle.mist_seals.is_empty(), "it rises before it does anything")
	mind.tick(god, you, Vector3.ZERO, 14.0, GodModels.RISE_TIME + 0.01)
	check(mind.phase == "", "and is ready after %.0f s" % GodModels.RISE_TIME)
	# It floats to keep its distance, over everything.
	god.position = Vector3(at.x, 0, at.z - 4.0)
	var was := Vector2(god.position.x - you.position.x, god.position.z - you.position.z).length()
	mind.cooldown = 99.0
	mind._cool_field = 99.0
	mind._cool_nova = 99.0
	mind._cool_lance = 99.0
	for i in 30:
		mind.tick(god, you, Vector3.ZERO, Vector2(god.position.x - you.position.x, god.position.z - you.position.z).length(), 0.1)
	var now := Vector2(god.position.x - you.position.x, god.position.z - you.position.z).length()
	check(now > was + 2.0, "too close, it floats back from you (%.1f m to %.1f m)" % [was, now])
	god.position = Vector3(at.x, isle.ground_at(at + Vector3(0, 0, -13)), at.z - 13.0)
	# Elixir rain: several flasks round you.
	mind.cooldown = 0.0
	mind.tick(god, you, Vector3.ZERO, 13.0, 0.01)
	var rain := isle.mist_seals.filter(func(m: MistSeal) -> bool: return m.style == MistSeal.Style.ELIXIR)
	check(mind.phase == "rain" and god.is_warning() and rain.size() == GodMind.RAIN_PER[0], "elixir rain: %d flasks fall round you, each told" % GodMind.RAIN_PER[0])
	drop_seals.call()
	await frames(1)
	mind.phase = ""
	mind.cooldown = 99.0
	# Fields of change: poisoned and held fast.
	mind._cool_field = 0.0
	mind.tick(god, you, Vector3.ZERO, 13.0, 0.01)
	check(mind.phase == "field" and isle.mist_seals.size() == 1 and isle.mist_seals[0].style == MistSeal.Style.CHANGE, "a field of change opens under you")
	var field: MistSeal = isle.mist_seals[0]
	field.set_physics_process(false)
	you.position = field.position
	var hp := you.hp
	field.strike()
	check(you.hp < hp and you.poison_left >= GodMind.CHANGE_POISON - 0.01 and you.rooted_left >= GodMind.CHANGE_ROOT - 0.01, "caught in it: poisoned %.0f s and held fast %.1f s" % [GodMind.CHANGE_POISON, GodMind.CHANGE_ROOT])
	drop_seals.call()
	await frames(1)
	mind.phase = ""
	mind._cool_field = 99.0
	# Crucible nova: close in, thrown back and set burning.
	ready_you.call()
	god.position = Vector3(at.x, isle.ground_at(at + Vector3(0, 0, -5)), at.z - 5.0)
	mind._cool_nova = 0.0
	mind.tick(god, you, Vector3.ZERO, 5.0, 0.01)
	check(mind.phase == "nova" and isle.mist_seals.size() == 1 and isle.mist_seals[0].style == MistSeal.Style.NOVA and is_equal_approx(isle.mist_seals[0].radius, GodMind.NOVA_REACH), "within %.0f m, its crucible gathers light" % GodMind.NOVA_REACH)
	var nova: MistSeal = isle.mist_seals[0]
	nova.set_physics_process(false)
	hp = you.hp
	nova.strike()
	check(you.hp < hp and you.velocity.length() > 6.0 and you.burn_time > 0.0, "and the nova throws you back burning")
	drop_seals.call()
	await frames(1)
	mind.phase = ""
	mind._cool_nova = 99.0
	# Crystal lance: a line of shards toward whoever stands furthest off.
	ready_you.call()
	god.position = Vector3(at.x, isle.ground_at(at + Vector3(0, 0, -16)), at.z - 16.0)
	mind._cool_lance = 0.0
	mind.tick(god, you, Vector3.ZERO, 16.0, 0.01)
	var shards := isle.mist_seals.filter(func(m: MistSeal) -> bool: return m.style == MistSeal.Style.SHARD)
	check(mind.phase == "lance" and shards.size() == GodMind.LANCE_SHARDS, "further off, a lance of %d shards strikes out toward you" % GodMind.LANCE_SHARDS)
	var toward := ((shards.back() as MistSeal).position - (shards.front() as MistSeal).position) * Vector3(1, 0, 1)
	check(toward.normalized().dot(Vector3(0, 0, 1)) > 0.95, "in a line, from it toward you")
	var shard: MistSeal = shards[2]
	shard.set_physics_process(false)
	you.position = shard.position
	shard.strike()
	check(you.slowed_left >= GodMind.SHARD_SLOW - 0.01, "a shard slows you %.1f s" % GodMind.SHARD_SLOW)
	drop_seals.call()
	await frames(1)
	mind.phase = ""
	# Once it has changed, a fan of lances.
	god.hp = god.max_hp * (float(GodMind.STAGES[0]) - 0.01)
	mind._brooded = 1
	mind._cool_lance = 0.0
	mind.tick(god, you, Vector3.ZERO, 16.0, 0.01)
	shards = isle.mist_seals.filter(func(m: MistSeal) -> bool: return m.style == MistSeal.Style.SHARD)
	check(mind.phase == "lance" and shards.size() == GodMind.LANCE_SHARDS * GodMind.LANCE_FAN, "once it has changed, %d lances at once (%d shards)" % [GodMind.LANCE_FAN, shards.size()])
	god.hp = god.max_hp
	mind._brooded = 0
	drop_seals.call()
	await frames(1)
	mind.phase = ""
	mind._cool_lance = 99.0
	# It aims where you are going: a ring of change and the first flask land ahead of you.
	ready_you.call()
	god.position = Vector3(at.x, isle.ground_at(at + Vector3(0, 0, -13)), at.z - 13.0)
	you.velocity = Vector3(5, 0, 0)
	mind._cool_field = 0.0
	mind.tick(god, you, Vector3.ZERO, 13.0, 0.01)
	var ring: Array = isle.mist_seals.filter(func(m: MistSeal) -> bool: return m.style == MistSeal.Style.CHANGE)
	check(ring.size() == 1 and (ring[0] as MistSeal).position.x > you.position.x + 2.0, "its ring of change opens where you are heading (%.1f m ahead)" % ((ring[0] as MistSeal).position.x - you.position.x if ring.size() == 1 else 0.0))
	drop_seals.call()
	await frames(1)
	mind.phase = ""
	mind._cool_field = 99.0
	mind.cooldown = 0.0
	mind.tick(god, you, Vector3.ZERO, 13.0, 0.01)
	var flasks: Array = isle.mist_seals.filter(func(m: MistSeal) -> bool: return m.style == MistSeal.Style.ELIXIR)
	var centre_x := 0.0
	for f: MistSeal in flasks: centre_x += f.position.x / flasks.size()
	check(flasks.size() == GodMind.RAIN_PER[0] and centre_x > you.position.x + 2.0, "and its flasks close round where you are going")
	you.velocity = Vector3.ZERO
	drop_seals.call()
	await frames(1)
	mind.phase = ""
	mind.cooldown = 99.0
	# Bots fight it: seen from far off, before the mutants round them, unless one is at their throat.
	var info := {"name": "Godslayer", "class": "ranger", "team": 0}
	var body := Avatar.new(isle, Net.BOT_BASE + 91, info)
	isle.add_child(body)
	var bot := BotPlayer.new(isle, body, info)
	isle.add_child(bot)
	await frames(3)
	bot.set_physics_process(false)
	bot.pawn.set_physics_process(false)
	bot.pawn.global_position = Vector3(at.x + 2.0, isle.ground_at(at + Vector3(2, 0, 16)) + 0.05, at.z + 16.0)
	god.position = Vector3(at.x, isle.ground_at(at + Vector3(0, 0, -14)), at.z - 14.0)
	check(god.position.distance_to(bot.pawn.global_position) > BotPlayer.SEE_ZOMBIES, "(the god is %.0f m off, past where a bot sees the rest)" % god.position.distance_to(bot.pawn.global_position))
	isle.spawn_zombie("mutant_wasp", bot.pawn.global_position + Vector3(0, 0, -9))
	bot._decide()
	check(bot._target == god, "a bot fights the god, though it is far and a mutant is nearer")
	var throat: Zombie = isle.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "mutant_wasp").front()
	throat.position = bot.pawn.global_position + Vector3(0, 0, -2.5)
	bot._decide()
	check(bot._target == throat, "but first whatever is at its throat")
	throat.release()
	bot.queue_free()
	await frames(2)
	# Below two thirds and one third: it broods, and grows quicker.
	ready_you.call()
	god.position = Vector3(at.x, isle.ground_at(at + Vector3(0, 0, -13)), at.z - 13.0)
	for stage in [1, 2]:
		god.hp = god.max_hp * (float(GodMind.STAGES[stage - 1]) - 0.01)
		var before := isle.zombies.size()
		mind.tick(god, you, Vector3.ZERO, 13.0, 0.01)
		check(mind.phase == "brood" and GodMind.stage_of(god) == stage, "below %d%% of its health it changes" % int(float(GodMind.STAGES[stage - 1]) * 100.0))
		mind.tick(god, you, Vector3.ZERO, 13.0, GodMind.BROOD_TIME + 0.01)
		check(isle.zombies.size() > before, "and mutants are born of it (%d)" % (isle.zombies.size() - before))
		mind.cooldown = 0.0
		mind.tick(god, you, Vector3.ZERO, 13.0, 0.01)
		check(is_equal_approx(mind.cooldown, GodMind.RAIN_EVERY * float(GodMind.QUICKER[stage])), "its arts come quicker (%.1f s)" % mind.cooldown)
		drop_seals.call()
		await frames(1)
		mind.phase = ""
		for z: Zombie in isle.zombies.duplicate():
			if z != god: z.release()
	# It falls: its long death, and then the dawn.
	check(is_equal_approx(MesenllaModels.death_time(id), GodModels.DEATH_TIME), "its death takes %.0f s" % GodModels.DEATH_TIME)
	d.boss_fallen(god)
	check(d._mist_boss_defeated and d.dawn_amount() >= 1.0, "when it falls, the dawn comes")
	for z: Zombie in isle.zombies.duplicate(): z.release()
	drop_seals.call()
	d.elapsed = 0.0
	d._mist_boss_spawned = false
	d._mist_boss_defeated = false
	ready_you.call()
	await frames(1)


## The Ascendant against Fontanova's own: it strikes the divine and the changed harder, its Deicide breaks
## a miniboss's attack, and the Ruin-Breaker goes through a Guardian's shield and into stone.
func _fonta_ascendant(isle: World) -> void:
	var you := isle.player
	var at := Vector3(0, isle.ground_at(Vector3(0, 0, 30)), 30)
	var was_class := you.class_id
	for z: Zombie in isle.zombies.duplicate(): z.release()
	await frames(1)
	var place := func(kind: String, ahead: float, side := 0.0) -> Zombie:
		var spot := at + Vector3(side, 0, -ahead)
		spot.y = isle.ground_at(spot)
		if not isle.spawn_zombie(kind, spot):
			return null
		var z: Zombie = isle.zombies.back()
		z.position = spot
		z.set_physics_process(false)
		z.hp = 10000.0
		z.max_hp = 10000.0
		return z
	you.setup_class("ascendant")
	you.chosen.clear()
	you.flags.clear()
	you.mods = Player.BASE_MODS.duplicate()
	you.spec_id = ""
	you.position = at
	you.rotation = Vector3.ZERO
	you.yaw = 0.0
	you.pitch = 0.0
	you.camera.rotation = Vector3.ZERO
	var snail: Zombie = place.call("mutant_snail", 3.0)
	var pole: Zombie = place.call("polemarch", 3.0, 3.0)
	var worshipper: Zombie = place.call("cult_worshipper", 3.0, -3.0)
	check(snail != null and pole != null and worshipper != null, "a mutant, a miniboss and a Worshipper to try it on")
	if snail == null or pole == null or worshipper == null:
		return
	check(is_equal_approx(AscendantKit.damage_scale(you, snail), 1.0 + AscendantKit.BANE) and is_equal_approx(AscendantKit.damage_scale(you, pole), 1.0 + AscendantKit.BANE)
		and is_equal_approx(AscendantKit.damage_scale(you, worshipper), 1.0), "the Ascendant strikes mutants and minibosses %d%% harder, and a mere Worshipper no harder" % roundi(AscendantKit.BANE * 100.0))
	you.flags["unbowed"] = true
	check(is_equal_approx(AscendantKit.hurt_scale(you), 1.0 - AscendantKit.UNBOWED), "Unbowed: with a miniboss near, less harm")
	you.flags.erase("unbowed")
	for z: Zombie in isle.zombies.duplicate(): z.release()
	await frames(1)
	# A Godslayer's Deicide on the Hierophant as it readies its flasks: the attack is broken.
	you.points = 4
	for step in Player.CORE_STEPS:
		you.choose_ability(step, 0)
	you.choose_ability(Player.CORE_STEPS, 0)
	check(you.spec_id == "godslayer", "a Godslayer")
	var hiero: Zombie = place.call("hierophant", 7.0)
	hiero._sees = true
	var hm := hiero.mesenlla_mind as CultMind
	hm.cooldown = 0.0
	hm.cooldown_b = 99.0
	hm.tick(hiero, you, Vector3.ZERO, 7.0, 0.01)
	await frames(1)
	var own := func() -> int: return isle.mist_seals.filter(func(m: MistSeal) -> bool: return m.source_id == hiero.net_id and not m.struck).size()
	check(hiero.is_warning() and own.call() == 3, "the Hierophant readies three flasks")
	var h0 := hiero.hp
	AscendantKit.deicide(you)
	check(you.deicide_on == hiero, "Deicide leaps on it")
	you.set_physics_process(true)
	for i in 120:
		if you._leap_t < 0.0:
			break
		await get_tree().physics_frame
	you.set_physics_process(false)
	await frames(1)
	check(hiero.hp < h0 and not hiero.is_warning() and hm.phase == "" and own.call() == 0, "and breaks its attack, though stuns do not touch it: its rings fade without landing")
	for seal: MistSeal in isle.mist_seals.duplicate(): seal.queue_free()
	for z: Zombie in isle.zombies.duplicate(): z.release()
	await frames(1)
	# The Ruin-Breaker Greataxe: through a Guardian's shield, and into stone.
	you.setup_class("infantry")
	you.position = at
	you.rotation = Vector3.ZERO
	you.yaw = 0.0
	you.camera.rotation = Vector3.ZERO
	var guard: Zombie = place.call("cult_guardian", 2.0)
	guard.look_at(Vector3(you.position.x, guard.position.y, you.position.z), Vector3.UP, true)
	var sword: Dictionary = WeaponDefs.ALL["sword"]
	var axe: Dictionary = WeaponDefs.ALL["ruin_greataxe"]
	var g0 := guard.hp
	isle.melee_hit(you, sword, you.melee_stats(sword))
	var by_sword := g0 - guard.hp
	g0 = guard.hp
	isle.melee_hit(you, axe, you.melee_stats(axe))
	var by_axe := g0 - guard.hp
	var plain := float(you.melee_stats(axe)["damage"]) / float(you.melee_stats(sword)["damage"])
	check(by_sword > 0.0 and absf(by_axe / by_sword - plain / float(ZombieDefs.ALL["cult_guardian"].get("shield_cut", 0.5))) < 0.05, "a sword glances off a Guardian's shield; the Greataxe goes through it")
	guard.release()
	await frames(1)
	var stony: Zombie = place.call("cult_worshipper", 2.0)
	stony.def = stony.def.duplicate()
	stony.def["stone"] = true # this one only: what counts is that it is stone
	var s0 := stony.hp
	isle.melee_hit(you, axe, you.melee_stats(axe))
	check(absf((s0 - stony.hp) - float(you.melee_stats(axe)["damage"]) * float(axe["breaker"])) < 1.0, "it strikes stone things %d%% harder" % roundi((float(axe["breaker"]) - 1.0) * 100.0))
	check(["earth_elemental", "great_revenant_elemental", "gargoyle"].all(func(k: String) -> bool: return ZombieDefs.ALL[k].get("stone", false)), "the elementals of stone and the gargoyles are stone")
	stony.release()
	# The Resin Repeater against a mutant bee.
	var bee: Zombie = place.call("mutant_bee", 6.0)
	check(bee != null and bee.flies, "a mutant bee flies, and the Repeater's bolts are made for it")
	for z: Zombie in isle.zombies.duplicate(): z.release()
	await frames(1)
	you.setup_class(was_class)
	you.position = at


func _fonta_mutants(isle: World) -> void:
	var you := isle.player
	var at := Vector3(0, isle.ground_at(Vector3(0, 0, 30)), 30)
	var ready_you := func() -> void:
		you.position = at
		you.hp = you.max_hp()
		you.guard_left = 0.0
		you.poison_left = 0.0
		you.rooted_left = 0.0
		you.burn_time = 0.0
		you.night_blind_left = 0.0
		you.velocity = Vector3.ZERO
		you._status_immune = 0.0
	var drop_seals := func() -> void:
		for seal: MistSeal in isle.mist_seals.duplicate(): seal.queue_free()
	var honey := func() -> Array:
		return isle.pickups.filter(func(p: Pickup) -> bool: return p.item_id == "honey")
	for z: Zombie in isle.zombies.duplicate(): z.release()
	drop_seals.call()
	await frames(1)
	# Who they are.
	for id: String in FontaModels.KINDS:
		var d: Dictionary = ZombieDefs.ALL[id]
		check(d["maps"].has("fontanova") and SpawnRules.is_archipelago(d) and CodexPanel.enemy_group(id) == 6 and Icons.exists(id) and str(d.get("lore", "")).length() > 60, id + ": of Fontanova, in the Codex with its icon and lore")
		check(not ZombieDefs.roams(id, 600, "vael") and not ZombieDefs.roams(id, 600, "village") and not ZombieDefs.roams(id, 600, "mists"), id + " stays in the Archipelagos")
		var model := MesenllaModels.build(id)
		check(MesenllaModels.KINDS.has(id) and model.has_node("Rig") and FontaMind.handles(id), id + " has its own model and mind")
		model.free()
		for table: Dictionary in [Zombie.MESENLLA_VOICES, Zombie.MESENLLA_HURT, Zombie.MESENLLA_DEATHS]:
			var sound: String = table.get(id, "")
			check(sound != "" and Sfx.NAMES.has(sound) and Net.SOUNDS.has(sound) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % sound), "%s has its own voice (%s)" % [id, sound])
	check(CodexPanel.enemy_group("kraken") == 9 and CodexPanel.enemy_group("cult_priest") == 8, "the cult has its own place in the Codex, and the bosses still come last")
	for i in 300:
		var pick := ZombieDefs.pick_roamer(900.0, "fontanova")
		if pick in ["beehive", "mutant_spider", "ostrich_rider"] or not (FontaModels.KINDS.has(pick) or CultMind.CULT.has(pick)):
			check(false, "hives, spiders and riders come only where the night puts them, never as roamers (%s)" % pick)
			break
	check(MistSeal.Style.INK == 17 and MistSeal.Style.DUST == 22 and Net.ANIMS.size() <= 63, "their strikes append wire styles and reuse animation slots")
	# Mutant Bee: a tell, a dive at where you stood, a poisoned sting; a step aside is enough.
	ready_you.call()
	check(isle.spawn_zombie("mutant_bee", at + Vector3(0, 0, -8)), "a Mutant Bee spawns")
	var bee: Zombie = isle.zombies.back()
	bee.set_physics_process(false)
	bee._sees = true
	var mind := bee.mesenlla_mind as FontaMind
	check(bee.flies and mind != null, "it flies, with its own mind")
	mind.cooldown = 0.0
	mind.tick(bee, you, Vector3.ZERO, 8.0, 0.01)
	check(mind.phase == "tell" and bee.is_warning() and bee._current_anim == "m_cast" and isle.mist_seals.is_empty(), "it curls its stinger forward before it dives, and nothing lands yet")
	var aim := mind.aim
	mind.tick(bee, you, Vector3.ZERO, 8.0, FontaMind.BEE_TELL + 0.01)
	check(mind.phase == "dive" and bee._current_anim == "m_dive", "then it dives")
	for i in 120:
		if mind.phase != "dive":
			break
		mind.tick(bee, you, Vector3.ZERO, 8.0, 1.0 / 30.0)
	check(mind.phase == "recover" and isle.mist_seals.size() == 1, "and stings where you stood")
	var sting: MistSeal = isle.mist_seals[0]
	sting.set_physics_process(false)
	you.position = aim + Vector3(4, 0, 0)
	var hp := you.hp
	sting.strike()
	check(you.hp == hp and you.poison_left <= 0.0, "a step aside and it misses")
	you.position = aim
	sting.strike()
	check(you.hp < hp and is_equal_approx(you.poison_left, FontaMind.STING_POISON), "where it lands it stings, and poisons you for %d s" % int(FontaMind.STING_POISON))
	drop_seals.call()
	await frames(1)
	bee.stun(0.5)
	check(mind.phase == "" and not bee.is_warning(), "a stun breaks off its attack")
	bee.release()
	# Honey: half the bees leave some.
	seed(11)
	var before := (honey.call() as Array).size()
	for i in 40:
		mind.on_death(bee)
	var dropped := (honey.call() as Array).size() - before
	check(dropped > 10 and dropped < 30, "about half the bees leave Honey (%d of 40)" % dropped)
	for p: Pickup in honey.call(): isle.remove_pickup(p)
	# Beehive: it grows where the map says, sends bees out when struck, spills Honey when broken.
	check(isle.hive_spots.size() == 6, "the map has six places where hives grow")
	var living := isle.count_living()
	check(isle.spawn_zombie("beehive", at + Vector3(8, 0, -8)), "a Beehive grows")
	var hive: Zombie = isle.zombies.back()
	hive.set_physics_process(false)
	check(isle.count_living() == living, "a hive is part of the island, not one of the night's hunters")
	var bees := isle.count_type("mutant_bee")
	hive.take_damage(10.0, Vector3.FORWARD, 0.0, hive.centre())
	check(isle.count_type("mutant_bee") == bees + FontaMind.HIVE_RELEASE, "struck, it sends out %d bees" % FontaMind.HIVE_RELEASE)
	hive.take_damage(10.0, Vector3.FORWARD, 0.0, hive.centre())
	check(isle.count_type("mutant_bee") == bees + FontaMind.HIVE_RELEASE, "not again at once")
	var hive_mind := hive.mesenlla_mind as FontaMind
	for i in 6:
		hive_mind._released = 0.0
		hive_mind.on_hurt(hive)
	var from_hive := isle.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and int(z.get_meta("from", -1)) == hive.net_id).size()
	check(from_hive == FontaMind.HIVE_BEES, "never more than %d of its bees at once" % FontaMind.HIVE_BEES)
	hive_mind.on_death(hive)
	check((honey.call() as Array).size() == FontaMind.HIVE_HONEY, "broken, it spills %d Honey" % FontaMind.HIVE_HONEY)
	for p: Pickup in honey.call(): isle.remove_pickup(p)
	for z: Zombie in isle.zombies.duplicate(): z.release()
	# Honey is saved for when the player is hurt.
	ready_you.call()
	you._buffs.erase("honey")
	var pot := isle.spawn_pickup_at(you.position, Pickup.Kind.FOOD, "honey")
	isle._scan_pickups_for(you)
	check(isle.pickups.has(pot) and not you._buffs.has("honey"), "Honey stays on the ground at full health")
	you.hp = you.max_hp() - 10.0
	isle._scan_pickups_for(you)
	check(not isle.pickups.has(pot) and is_equal_approx(you.hp, you.max_hp()) and you._buffs.has("honey") and is_equal_approx(float(you._buffs["honey"]["val"]), PowerDefs.HONEY_SPEED) and is_equal_approx(float(you._buffs["honey"]["left"]), PowerDefs.HONEY_HASTE), "an injured player collects Honey for healing and speed")
	you._buffs["honey"]["left"] = 1.0
	var pot2 := isle.spawn_pickup_at(you.position, Pickup.Kind.FOOD, "honey")
	isle._scan_pickups_for(you)
	check(isle.pickups.has(pot2) and is_equal_approx(float(you._buffs["honey"]["left"]), 1.0), "at full health another Honey stays on the ground even while the boost is active")
	you.hp = you.max_hp() - 40.0
	isle._scan_pickups_for(you)
	check(not isle.pickups.has(pot2) and is_equal_approx(you.hp, you.max_hp() - 40.0 + float(PowerDefs.FOODS["honey"]["heal"])) and is_equal_approx(float(you._buffs["honey"]["left"]), PowerDefs.HONEY_HASTE), "a second Honey taken while injured heals and refreshes the boost")
	# Something freed out from under the list of pickups does not stop you taking what is there.
	var gone := isle.spawn_pickup_at(you.position + Vector3(30, 0, 0), Pickup.Kind.FOOD, "apple")
	gone.free()
	you.hp = you.max_hp() - 40.0
	var pot4 := isle.spawn_pickup_at(you.position, Pickup.Kind.FOOD, "honey")
	isle._scan_pickups_for(you)
	check(not isle.pickups.has(pot4) and isle.pickups.all(func(k: Variant) -> bool: return is_instance_valid(k)), "a freed pickup in the list is let go of, and Honey is still taken")
	you.hp = you.max_hp()
	you._buffs.erase("honey")
	check(PowerDefs.FOODS["honey"]["weight"] == 0.0 and PowerDefs.mesh("honey") != null, "Honey is never found lying about, only dropped, and has its own pot")
	# Mutant Wasp: the stinger from afar, which poisons; close in, a dive to bite.
	ready_you.call()
	check(isle.spawn_zombie("mutant_wasp", at + Vector3(0, 0, -10)), "a Mutant Wasp spawns")
	var wasp: Zombie = isle.zombies.back()
	wasp.set_physics_process(false)
	wasp._sees = true
	mind = wasp.mesenlla_mind as FontaMind
	mind.cooldown = 0.0
	mind.tick(wasp, you, Vector3.ZERO, 10.0, 0.01)
	check(mind.phase == "tell" and wasp.is_warning(), "at range it arches its abdomen under itself first")
	mind.tick(wasp, you, Vector3.ZERO, 10.0, FontaMind.WASP_TELL + 0.01)
	var stingers := isle._projectiles.filter(func(p: Projectile) -> bool: return p.active and p.source == "mutant_wasp")
	check(stingers.size() == 1 and wasp._current_anim == "m_throw", "then shoots its stinger")
	if stingers.size() == 1:
		var stinger: Projectile = stingers[0]
		ready_you.call()
		await get_tree().physics_frame
		for i in 60:
			if not stinger.active:
				break
			stinger._fly(1.0 / 30.0)
		check(you.hp < you.max_hp() and is_equal_approx(you.poison_left, FontaMind.WASP_POISON), "which poisons you for %d s" % int(FontaMind.WASP_POISON))
	for p: Projectile in isle._projectiles:
		if p.active: p.stop()
	mind.phase = ""
	mind.cooldown = 0.0
	mind.tick(wasp, you, Vector3.ZERO, 2.0, 0.01)
	mind.tick(wasp, you, Vector3.ZERO, 2.0, FontaMind.WASP_TELL + 0.01)
	check(mind.phase == "dive", "close in, it dives to bite")
	wasp.release()
	# Wasp-Hive Snail: its nest shudders, then a wasp crawls out; no more than three of its own.
	check(isle.spawn_zombie("wasp_hive_snail", at + Vector3(0, 0, -12)), "a Wasp-Hive Snail spawns")
	var nest: Zombie = isle.zombies.back()
	nest.set_physics_process(false)
	nest._sees = true
	mind = nest.mesenlla_mind as FontaMind
	for i in 5:
		mind.cooldown = 0.0
		mind.tick(nest, you, Vector3.ZERO, 12.0, 0.01)
		check(i > 0 or (mind.phase == "tell" and nest.is_warning()), "its nest shudders first")
		mind.tick(nest, you, Vector3.ZERO, 12.0, FontaMind.NEST_TELL + 0.01)
	var wasps := isle.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and int(z.get_meta("from", -1)) == nest.net_id).size()
	check(wasps == FontaMind.NEST_WASPS, "then wasps crawl out of it, %d of its own at most" % FontaMind.NEST_WASPS)
	for z: Zombie in isle.zombies.duplicate(): z.release()
	# Mutant Snail: a trail behind it, poison or fire, that lasts.
	ready_you.call()
	check(isle.spawn_zombie("mutant_snail", at + Vector3(0, 0, -6)), "a Mutant Snail spawns")
	var snail: Zombie = isle.zombies.back()
	snail.set_physics_process(false)
	var trails := FontaTrails.of(isle)
	for step in 6:
		snail.position = at + Vector3(0, 0, -6 + step * 1.4)
		trails.track(snail)
	var laid := trails._life.filter(func(life: float) -> bool: return life > 0.0).size()
	check(laid >= 4, "a snail leaves a trail as it crawls (%d)" % laid)
	you.position = at + Vector3(0, 0, -2)
	trails._check = 0.0
	trails._process(0.01)
	var poisoned := FontaMind.trail_of(snail) == "poison"
	check(you.poison_left > 0.0 if poisoned else you.burn_time > 0.0, "stepping in it %s" % ("poisons you" if poisoned else "sets you alight"))
	trails._process(FontaTrails.TRAIL_LIFE)
	check(trails._life.all(func(life: float) -> bool: return life <= 0.0), "and it is gone after %d s" % int(FontaTrails.TRAIL_LIFE))
	snail.release()
	# Mutant Spider: perched head down on a trunk, on the bark, until you come near; its web roots and poisons.
	ready_you.call()
	check(isle.spider_trunks.size() >= 10, "the island's trees have trunks to cling to (%d)" % isle.spider_trunks.size())
	var trunk: Dictionary = isle.spider_trunks[0]
	var tree: Vector3 = trunk["at"]
	you.position = tree + Vector3(25, 0, 0)
	you.position.y = isle.ground_at(you.position)
	var spider: Zombie = null
	var placed := false
	for i in 30:
		if isle.spawn_spider():
			placed = true
			break
	check(placed, "a spider takes to a tree a way off from you")
	spider = isle.zombies.back()
	spider.set_physics_process(false)
	mind = spider.mesenlla_mind as FontaMind
	var home: Dictionary = {}
	for p: Dictionary in isle.spider_trunks:
		if home.is_empty() or Vector2((p["at"] as Vector3).x - spider.position.x, (p["at"] as Vector3).z - spider.position.z).length() < Vector2((home["at"] as Vector3).x - spider.position.x, (home["at"] as Vector3).z - spider.position.z).length():
			home = p
	var off := Vector2((home["at"] as Vector3).x - spider.position.x, (home["at"] as Vector3).z - spider.position.z).length()
	var up := spider.position.y + FontaMind.SPIDER_RIG - isle.ground_at(home["at"])
	check(mind.perched and is_equal_approx(off, float(home["girth"]) + FontaMind.CLING), "it clings on the bark of its trunk, not inside it (%.2f m out)" % off)
	check(up >= FontaMind.PERCH_LOW - 0.01 and up <= FontaMind.PERCH_HIGH + 0.01 and up <= maxf(float(home["high"]), FontaMind.PERCH_LOW) + 0.01, "below the leaves (%.1f m up)" % up)
	spider._sees = true
	mind.tick(spider, you, Vector3.ZERO, 30.0, 0.1)
	check(mind.perched and spider._current_anim == "m_sink" and mind.phase == "", "far off, it waits head down")
	# On the side it faces, out from its trunk.
	you.position = spider.position + Vector3(sin(spider.rotation.y), 0, cos(spider.rotation.y)) * 6.0
	you.position.y = isle.ground_at(you.position)
	mind.tick(spider, you, Vector3.ZERO, 6.0, 0.1)
	check(mind.phase == "pounce" and isle.mist_seals.size() == 1, "come near and it drops on you, its landing marked")
	var web: MistSeal = isle.mist_seals[0]
	web.set_physics_process(false)
	for i in 40:
		mind.tick(spider, you, Vector3.ZERO, 3.0, 1.0 / 30.0)
	check(not mind.perched and mind.phase == "" and absf(spider.position.y - isle.ground_at(spider.position)) < 0.3, "and lands on the ground")
	you.position = web.position
	web.strike()
	check(you.rooted_left >= FontaMind.WEB_ROOT - 0.01 and you.poison_left >= FontaMind.WEB_POISON - 0.01, "its web holds you and poisons you")
	drop_seals.call()
	await frames(1)
	spider.release()
	isle.spawn_spider()
	spider = isle.zombies.back()
	spider.set_physics_process(false)
	spider.stun(0.5)
	check(not (spider.mesenlla_mind as FontaMind).perched, "a stun knocks a spider off its tree")
	spider.release()
	# Battle Ostrich: paws the ground, charges, and kicks away whoever it reaches.
	ready_you.call()
	check(isle.spawn_zombie("battle_ostrich", at + Vector3(0, 0, -12)), "a Battle Ostrich spawns")
	var ostrich: Zombie = isle.zombies.back()
	ostrich.set_physics_process(false)
	ostrich._sees = true
	mind = ostrich.mesenlla_mind as FontaMind
	mind.cooldown = 0.0
	mind.tick(ostrich, you, Vector3.ZERO, 12.0, 0.01)
	check(mind.phase == "tell" and ostrich.is_warning(), "it paws the ground before it charges")
	mind.tick(ostrich, you, Vector3.ZERO, 12.0, FontaMind.CHARGE_TELL_OSTRICH + 0.01)
	check(mind.phase == "charge" and ostrich._current_anim == "m_charge", "then charges")
	for i in 90:
		if mind.phase != "charge":
			break
		mind.tick(ostrich, you, Vector3.ZERO, ostrich.position.distance_to(you.position), 1.0 / 30.0)
	check(isle.mist_seals.size() == 1, "and kicks you when it reaches you")
	var kick: MistSeal = isle.mist_seals[0]
	kick.set_physics_process(false)
	hp = you.hp
	kick.strike()
	check(you.hp < hp and Vector2(you.velocity.x, you.velocity.z).length() > 5.0, "the kick throws you away")
	drop_seals.call()
	await frames(1)
	ostrich.release()
	# Ember Moth: wings spread a second, then the burning dust dazzles and sets alight.
	ready_you.call()
	check(isle.spawn_zombie("ember_moth", at + Vector3(0, 0, -10)), "an Ember Moth spawns")
	var moth: Zombie = isle.zombies.back()
	moth.set_physics_process(false)
	await frames(2)
	var wing := moth.global_transform * Vector3(1.13, 0.53, 0)
	var wing_hit := isle.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(wing + Vector3.BACK * 4.0, wing + Vector3.FORWARD * 4.0, Zombie.LAYER))
	check(wing_hit.get("collider") == moth, "a ranged shot beside the Ember Moth's body hits its wing")
	moth._sees = true
	mind = moth.mesenlla_mind as FontaMind
	mind.cooldown = 0.0
	mind.tick(moth, you, Vector3.ZERO, 10.0, 0.01)
	check(mind.phase == "tell" and moth.is_warning() and isle.mist_seals.is_empty(), "it spreads its wings, eye-spots blazing")
	mind.tick(moth, you, Vector3.ZERO, 10.0, FontaMind.MOTH_TELL * 0.5)
	check(isle.mist_seals.is_empty(), "and holds them")
	mind.tick(moth, you, Vector3.ZERO, 10.0, FontaMind.MOTH_TELL * 0.5 + 0.01)
	check(isle.mist_seals.size() == 1 and moth._current_anim == "m_throw", "then claps them")
	var dust: MistSeal = isle.mist_seals[0]
	dust.set_physics_process(false)
	you.position = dust.position
	dust.strike()
	check(you.night_blind_left >= FontaMind.DUST_BLIND - 0.01 and you.burn_time >= FontaMind.DUST_BURN - 0.01, "the dust dazzles you and sets you alight")
	drop_seals.call()
	await frames(1)
	moth.release()
	# Thornback: blows from the front glance off its shell.
	check(isle.spawn_zombie("thornback", at + Vector3(0, 0, -6)), "a Thornback spawns")
	var tortoise: Zombie = isle.zombies.back()
	tortoise.set_physics_process(false)
	tortoise.rotation.y = 0.0
	var full := tortoise.hp
	tortoise.take_damage(40.0, Vector3(0, 0, -1), 0.0, tortoise.centre())
	var front := full - tortoise.hp
	tortoise.hp = full
	tortoise.take_damage(40.0, Vector3(0, 0, 1), 0.0, tortoise.centre())
	var back := full - tortoise.hp
	check(front > 0.0 and is_equal_approx(front * 2.0, back), "struck from the front it takes half (%.0f of %.0f)" % [front, back])
	tortoise.release()
	# The night: hives grow at its start, spiders take to the trees from 3:20.
	for z: Zombie in isle.zombies.duplicate(): z.release()
	ready_you.call()
	isle.director.elapsed = 10.0
	isle.director._tick_fontanova()
	check(isle.count_type("beehive") == isle.hive_spots.size(), "the hives grow where the map says, at the start of the night")
	isle.director._tick_fontanova()
	check(isle.count_type("beehive") == isle.hive_spots.size(), "once a night")
	check(isle.count_type("mutant_spider") == 0, "no spiders yet")
	isle.director.elapsed = Director.SPIDERS_FROM + 1.0
	you.position = tree + Vector3(25, 0, 0)
	you.position.y = isle.ground_at(you.position)
	for i in 10:
		isle.director._next_spider = 0.0
		isle.director._tick_fontanova()
	check(isle.count_type("mutant_spider") == Director.MAX_SPIDERS, "from %d:%02d spiders wait in the trees, %d at most" % [int(Director.SPIDERS_FROM) / 60, int(Director.SPIDERS_FROM) % 60, Director.MAX_SPIDERS])
	for z: Zombie in isle.zombies.duplicate(): z.release()
	ready_you.call()
	# How each of them dies: in stages, the body moving through them, the god's glow going out, and
	# whole again when the same creature comes back.
	for id: String in FontaModels.KINDS:
		var spot := at + Vector3(0, 2.2 if id in FontaModels.FLYERS else 0.0, -8)
		if not isle.spawn_zombie(id, spot):
			check(false, id + " spawns to be killed")
			continue
		var z: Zombie = isle.zombies.back()
		z.position = spot
		var rig := z._visual.get_node("Rig") as Node3D
		var pose_of := func() -> Array:
			var out: Array = [z._visual.transform]
			for n in z._visual.find_children("*", "Node3D", true, false):
				out.append((n as Node3D).transform)
			return out
		var rest: Array = pose_of.call()
		z.take_damage(z.hp + 1000.0, Vector3.ZERO, 0.0, z.centre())
		var poses: Array[Array] = []
		var t := 0.0
		while z.active and t < 4.0:
			z._physics_process(1.0 / 30.0)
			t += 1.0 / 30.0
			if absf(fmod(t, 0.5)) < 1.0 / 30.0:
				poses.append(pose_of.call())
		var same := func(a: Array, b: Array) -> bool:
			for i in a.size():
				if not (a[i] as Transform3D).is_equal_approx(b[i]):
					return false
			return true
		var moved := poses.filter(func(p: Array) -> bool: return not same.call(p, rest)).size()
		var distinct := 0
		for i in range(1, poses.size()):
			if not same.call(poses[i], poses[i - 1]):
				distinct += 1
		check(t >= FontaModels.death_time(id) - 0.1 and moved >= 3 and distinct >= 2, "%s dies in stages over %.1f s (%d poses)" % [id, FontaModels.death_time(id), distinct + 1])
		var beat := "splash" if id in ["mutant_bee", "mutant_wasp"] else "dust" if id == "ember_moth" else "slump" if id == "mutant_spider" else "spill" if id in FontaModels.SNAILS else "crack" if id == "beehive" else "thud"
		check(not z.active and z._visual.has_meta("did_" + beat), "%s: the moment it hits the ground is marked (%s), and the body is gone after" % [id, beat])
		isle.spawn_zombie(id, spot)
		var again: Zombie = isle.zombies.back()
		if again == z:
			check(same.call(pose_of.call(), rest) and not z._visual.has_meta("landed_at") and z._visual.find_children("*", "MeshInstance3D", true, false).all(func(m: Node) -> bool: return (m as MeshInstance3D).visible), "%s comes back whole" % id)
		for other: Zombie in isle.zombies.duplicate(): other.release()
	# The wasp's stinger is its own, not an arrow.
	isle.spawn_enemy_arrow(at + Vector3(0, 2, 0), at + Vector3(0, 2, 10), 5.0, 30.0, false, "mutant_wasp")
	var shot: Projectile = null
	for n in isle.find_children("*", "Projectile", true, false):
		if (n as Projectile).active and (n as Projectile).source == "mutant_wasp":
			shot = n
	check(shot != null and shot.mesh != World._arrow_mesh and shot.spins and shot.poison_trail, "a Mutant Wasp's stinger flies as a stinger, corkscrewing and venomous, not as an arrow")
	if shot:
		shot.stop()


## Coastal flyers exercise real wind-ups, dodges, interruption, damage and pool reuse.
func _vael_sky(vael: World) -> void:
	for seal: MistSeal in vael.mist_seals.duplicate(): seal.queue_free()
	await frames(1)
	var you := vael.player
	var saved := you.position
	var at := Vector3(0, vael.ground_at(Vector3(0, 0, 40)), 40)
	you.position = at
	you.guard_left = 0.0
	for id: String in VaelSkyMind.KINDS:
		check(ZombieDefs.roams(id, 600, "vael") and not ZombieDefs.roams(id, 600, "lantern_road") and not ZombieDefs.roams(id, 600, "village"), id + " stays in Port Vael")
		check(not ZombieDefs.roams(id, 10, "vael") and Icons.exists(id) and CodexPanel.enemy_group(id) == 5, id + " has a timed arrival, icon and Codex entry")
		for suffix: String in ["call", "release", "hurt", "death"]:
			check(Sfx.NAMES.has(id + "_" + suffix) and Net.SOUNDS.has(id + "_" + suffix), id + " has its own " + suffix)
		check(vael.spawn_zombie(id, at + Vector3(0, 0, -10)), id + " spawns from its pool")
		var z: Zombie = vael.zombies.back()
		z.set_physics_process(false)
		z._sees = true
		var mind := z.mesenlla_mind as VaelSkyMind
		check(z.flies and mind != null and z.position.y > vael.ground_at(z.position) + 2, id + " flies with its own mind")
		mind.cooldown = 0
		mind.tick(z, you, Vector3.ZERO, 10, 0)
		check(mind.phase == "tell" and z.is_warning() and vael.mist_seals.is_empty(), id + " warns before releasing damage")
		z._animate_custom(0.1, 1)
		# Stun before release prevents any attack.
		z.stun(0.6)
		check(mind.phase == "" and not z.is_warning() and vael.mist_seals.is_empty(), id + " stun interrupts wind-up")
		z._stun = 0
		z._sees = true
		mind.cooldown = 0
		mind.tick(z, you, Vector3.ZERO, 10, 0)
		mind.tick(z, you, Vector3.ZERO, 10, float(VaelSkyMind.TELLS[id]) + 0.01)
		check(mind.phase == "recover" and not z.is_warning() and not vael.mist_seals.is_empty(), id + " releases and enters recovery")
		var shots := vael.mist_seals.duplicate()
		check(shots.size() == (3 if id == "storm_ray" else 1), id + " has the right attack pattern")
		var seal: MistSeal = shots[0]
		seal.set_physics_process(false)
		var hit_at := seal.position + (Vector3.RIGHT * 2.7 if id == "bell_wraith" else Vector3.ZERO)
		you.position = hit_at + Vector3.RIGHT * 10
		you.hp = you.max_hp()
		var hp_before := you.hp
		seal.strike()
		check(you.hp == hp_before, id + " can be dodged")
		you.position = seal.position if id == "bell_wraith" else hit_at
		if id == "bell_wraith":
			seal.strike()
			check(you.hp == hp_before and not seal.contains(you.position), "the knell has a safe centre")
		you.position = hit_at
		you._status_immune = 0
		you.frozen_left = 0
		you.guard_left = 0
		seal.strike()
		check(you.hp < hp_before, id + " hurts inside the marked area")
		for s: MistSeal in shots: s.queue_free()
		await frames(1)
		# Joined phones display the same pose and tell from snapshot state.
		z.puppet = true
		z.net_apply(z.position, 0, 64, 1.0, "m_cast", 1.0)
		z._animate_custom(0.1, 1)
		check(z.is_warning() and z._current_anim == "m_cast", id + " receives its ranged pose on a joined phone")
		z.puppet = false
		# Low recovery reaches a hittable height; steering stays in the playable bounds.
		you.position = at
		mind.phase = "recover"
		mind.left = VaelSkyMind.RECOVERY
		for i in 108: mind.tick(z, you, Vector3.ZERO, 10, 1.0 / 60)
		check(z.position.y < at.y + 2.5 and absf(z.position.x) < vael.half_size, id + " recovers low inside map bounds")
		z.release()
		check(vael.spawn_zombie(id, at + Vector3(0, 0, -10)), id + " reuses its pooled body")
		z = vael.zombies.back()
		check(z._current_anim == "" and not z.is_warning() and (z.mesenlla_mind as VaelSkyMind).phase == "", id + " clears its attack when reused")
		z.set_physics_process(false)
		z._die()
		z._physics_process(0.1)
		z.release()
	check(MistSeal.Style.SALT == 14 and MistSeal.Style.KNELL == 16 and Net.ANIMS.size() <= 64, "coastal impacts append wire styles and reuse animation slots")
	# With all three ranged slots occupied, the director keeps spawning ground enemies.
	for id: String in VaelSkyMind.KINDS: vael.spawn_zombie(id, at + Vector3(0, 0, -15))
	vael.director.elapsed = 600
	for i in 50: check(vael.director._pick_roamer() not in VaelSkyMind.KINDS, "the ranged population is capped at three")
	for z: Zombie in vael.zombies.duplicate(): z.release()
	you.position = at
	vael.director.elapsed = 690.0
	vael.director._tick_vael()
	check(vael.count_type("leviathan") == 1, "the former road boss rises in the harbour at 11:30")
	vael.director._tick_vael()
	check(vael.count_type("leviathan") == 1, "the coastal Leviathan is summoned once")
	for z: Zombie in vael.zombies.duplicate(): z.release()
	you.position = saved


## The Kraken, the end of Port Vael's night: it rises only once the Hollow Sovereign and the Leviathan
## have both fallen, holds the tide in, can be struck by blade, arrow and Trident, uses each of its
## arts in its own third of its health, and dawn waits for it.
func _kraken_finale(coast: World) -> void:
	var d := coast.director
	var you := coast.player
	var saved := you.position
	for z: Zombie in coast.zombies.duplicate(): z.release()
	var def: Dictionary = ZombieDefs.ALL[Director.KRAKEN]
	check(def.get("vael_boss", false) and def.get("rooted", false) and VaelMind.handles(Director.KRAKEN) and Icons.exists("kraken") and Director.BOSS_CARDS.has(Director.KRAKEN)
		and Game.zombie_pool_plan().has(Director.KRAKEN) and str(def.get("lore", "")).length() > 80, "the Kraken is the coast's last boss, with its card, its icon and its lore")
	for sound: String in ["kraken_emerge", "kraken_roar", "kraken_ink", "kraken_whirlpool", "kraken_end", "boss_bells_kraken"]:
		check(Sfx.NAMES.has(sound) and Net.SOUNDS.has(sound) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % sound), "%s sound" % sound)
	# It waits for both royals.
	d._kraken_at = -1.0
	d._kraken_risen = false
	d._kraken_fallen = false
	d._mist_boss_defeated = false
	d._coastal_leviathan = true
	d.elapsed = 800.0
	d._tick_kraken()
	check(d._kraken_at < 0.0 and coast.count_type(Director.KRAKEN) == 0, "not while the Hollow Sovereign stands")
	d._mist_boss_defeated = true
	coast.spawn_zombie("leviathan", coast.vael_sites.enemy_site(15.0, 190.0, VaelSites.Shore.WATERLINE))
	d._tick_kraken()
	check(d._kraken_at < 0.0, "nor while the Leviathan does")
	for z: Zombie in coast.zombies.duplicate(): z.release()
	d._tick_kraken()
	check(d._kraken_at >= d.elapsed + Director.KRAKEN_AFTER - 0.01 and coast.count_type(Director.KRAKEN) == 0, "once both have fallen, the harbour goes still for %d s" % int(Director.KRAKEN_AFTER))
	d.elapsed = d._kraken_at + 0.1
	d._tick_kraken()
	check(coast.count_type(Director.KRAKEN) == 1 and d._kraken_risen and coast.tide.surging(), "then the Kraken rises, and holds the tide in")
	var beast: Zombie = coast.zombies.filter(func(z: Zombie) -> bool: return z.type_id == Director.KRAKEN).front()
	check(Vector2(beast.position.x - Director.KRAKEN_FROM.x, beast.position.z - Director.KRAKEN_FROM.z).length() < 4.0, "in front of the quay")
	check(beast._visual.find_children("Arm*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.name.begins_with("Arm") and n.name.length() == 4).size() == KrakenModels.ARMS
		and beast._visual.get_node_or_null("Body/Crown") != null and beast._visual.get_node_or_null("Body/Eyes") != null, "eight arms, its crown of drowned towers, its eyes")
	# It can be struck: by a blade from the water's edge, by an arrow, by the Trident.
	beast.set_physics_process(false)
	var mind := beast.mesenlla_mind as VaelMind
	mind.phase = ""
	beast.hp = beast.max_hp
	var edge := beast.position + Vector3(0, 0, -(VaelMind.KRAKEN_BODY + 2.0))
	you.position = Vector3(edge.x, coast.ground_at(edge), edge.z)
	you.look_at(Vector3(beast.position.x, you.position.y, beast.position.z), Vector3.UP)
	you.yaw = you.rotation.y
	var h0 := beast.hp
	you.pitch = 0.0
	you.camera.rotation = Vector3.ZERO
	var sword: Dictionary = WeaponDefs.ALL["sword"]
	var hit := coast.melee_hit(you, sword, you.melee_stats(sword))
	check(hit > 0 and beast.hp < h0, "a blade from the water's edge reaches it (%.0f)" % (h0 - beast.hp))
	# Struck, it flashes, but its whirlpool keeps its own shader: animating it must still find it.
	var whirl := beast._visual.get_node("Whirl") as MeshInstance3D
	check(beast._flash > 0.0 and whirl.material_override is ShaderMaterial and not beast._parts.has(whirl), "a blow flashes the Kraken but not its whirlpool")
	var foams := beast._visual.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return m.has_meta("no_flash"))
	check(foams.size() >= 2 and foams.all(func(m: Node) -> bool: return not beast._parts.has(m)), "nor the foam and water round it (%d)" % foams.size())
	beast._current_anim = "m_pull"
	MesenllaModels.animate(beast, beast._visual, 0.05, 0.0)
	check((whirl.material_override as ShaderMaterial).get_shader_parameter("strength") > 0.0, "the whirlpool still turns while it flashes")
	await get_tree().physics_frame # the physics world catches up with where everything stands
	var space := coast.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(you.eye_position(), beast.centre(), Zombie.LAYER)
	var found := space.intersect_ray(ray)
	check(not found.is_empty() and found["collider"] == beast, "an arrow or a bolt finds its body (layer %d, %s)" % [beast.collision_layer, str(found.get("collider", null))])
	# Its arts, each in its own third.
	check(VaelMind.kraken_stage(beast) == 0, "whole, it is in its first third")
	beast.hp = beast.max_hp * 0.6
	check(VaelMind.kraken_stage(beast) == 1, "below two thirds, its second")
	beast.hp = beast.max_hp * 0.3
	check(VaelMind.kraken_stage(beast) == 2, "below one third, its last")
	beast.hp = beast.max_hp
	you.position = Vector3(edge.x, coast.ground_at(edge), edge.z) + Vector3(0, 0, -8)
	you.guard_left = 0.0
	mind._decreed = 0
	mind._cooldown_d = 0.0
	var far_position := you.position
	you.position = Vector3(edge.x, coast.ground_at(edge), edge.z)
	beast._sees = true
	mind._kraken(beast, you, 0.016)
	var sweep: MistSeal = coast.mist_seals.back() if not coast.mist_seals.is_empty() else null
	var back := beast.position + Vector3.BACK * (VaelMind.KRAKEN_BODY + 2.0)
	back.y = coast.ground_at(back)
	check(sweep != null and sweep.style == MistSeal.Style.KRAKEN_SWEEP and sweep.contains(you.position) and not sweep.contains(back), "the Kraken sweeps toward the player and leaves the other side safe")
	if sweep:
		sweep.queue_free()
	await frames(2)
	you.position = far_position
	mind.phase = ""
	mind.cooldown = 0.0
	mind._cooldown_d = 99.0
	mind._cooldown_e = 99.0
	mind.cooldown_b = 99.0
	mind._cooldown_c = 99.0
	beast._sees = true
	var seals_before := coast.mist_seals.size()
	mind._kraken(beast, you, 0.016)
	check(mind.phase == "slam" and beast.is_warning() and coast.mist_seals.size() > seals_before, "its arms rear over you and a ring shows where they will come down (%s, %d)" % [mind.phase, coast.mist_seals.size() - seals_before])
	await get_tree().physics_frame
	for s: MistSeal in coast.mist_seals.duplicate(): s.queue_free()
	mind.phase = ""
	beast.hp = beast.max_hp * 0.6
	mind._kraken(beast, you, 0.016)
	check(mind.phase == "pull" and beast._current_anim == "m_pull" and coast.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "drowned_sailor").size() > 0, "at two thirds it roars, turns the sea round itself and raises the drowned")
	var was := you.position
	you.global_position = beast.position + Vector3(0, 0, -(VaelMind.KRAKEN_BODY + 8.0))
	you.global_position.y = coast.ground_at(you.global_position)
	VaelMind.whirl(coast)
	check(you.is_lured(), "its whirlpool draws you toward it")
	you.position = was
	mind.phase = ""
	mind.cooldown_b = 0.0
	mind.cooldown = 99.0
	mind._kraken(beast, you, 0.016)
	check(mind.phase == "ink" and coast.mist_seals.any(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.INK), "in its second third it spits ink (%s, %d rings)" % [mind.phase, coast.mist_seals.size()])
	if not coast.mist_seals.any(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.INK):
		return
	var ink: MistSeal = coast.mist_seals.filter(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.INK).front()
	you.global_position = ink.global_position
	ink.elapsed = ink.warning
	ink.strike()
	check(you.night_blind_left > 0.0, "ink in your eyes: the dark closes in")
	for s: MistSeal in coast.mist_seals.duplicate(): s.queue_free()
	for z: Zombie in coast.zombies.duplicate():
		if z != beast: z.release()
	# Its fall: dawn can come, the tide is let go, and its hoard washes up.
	var loot := coast.pickups.size()
	beast.set_physics_process(true)
	beast.take_damage(99999.0, Vector3.BACK, 0.0, beast.centre())
	await get_tree().physics_frame
	check(d._kraken_fallen and not coast.tide.surging() and coast.pickups.size() >= loot + VaelMind.KRAKEN_HOARD, "its fall: dawn can come, the tide goes free, and its hoard washes up")
	for i in 400:
		if coast.count_type(Director.KRAKEN) == 0:
			break
		await get_tree().physics_frame
	for z: Zombie in coast.zombies.duplicate(): z.release()
	for p: Pickup in coast.pickups.duplicate(): coast.remove_pickup(p)
	d._kraken_fallen = false
	d._kraken_risen = false
	d._kraken_at = -1.0
	you.position = saved


func _coastal_campaign() -> void:
	check(not Game.MAPS.has("lantern_road") and not Places.ORDER.has("lantern_road"), "Lantern Road is retired from selection and atlas")
	var saved := Game.night_map
	Game.night_map = "lantern_road"
	check(Game.current_map() == "vael" and Game.night_length() == 900.0, "retired map migrates to the fifteen-minute coast")
	Game.night_map = "vael"
	check(Game.zombie_pool_plan().has("leviathan"), "the coast reserves the former road boss")
	check(ZombieDefs.ALL["barnacle_brute"]["hp"] == 290.0 and ZombieDefs.ALL["harbourmaster"]["hp"] == 700.0, "coastal heavies have lower health")
	check(VaelVault.RISE >= 1.8 and KrakenModels.SEGMENTS >= 20, "stone-wall vault and continuous tentacle joints")
	Game.night_map = saved


func _coastal_repairs(coast: World) -> void:
	var you := coast.player
	var at := Vector3(0,coast.ground_at(Vector3(0,0,40)),40)
	for id: String in ["harbourmaster","hollow_sovereign","kraken_arm","leviathan","kraken"]:
		check(coast.spawn_zombie(id,at), id+" immunity fixture spawns")
		var boss: Zombie = coast.zombies.back()
		boss.set_physics_process(false)
		var from := boss.position
		boss.stun(5)
		boss.freeze(5)
		boss.slow(5)
		boss.root(5,true)
		boss.pull_to(from+Vector3.RIGHT*10)
		boss.haul_to(from+Vector3.RIGHT*10)
		boss.drift_to(from+Vector3.RIGHT*10,10)
		boss.blind_for(5)
		boss.flinch(5)
		var hp_before := boss.hp
		boss.take_damage(1,Vector3.RIGHT,100,boss.centre())
		if boss.is_miniboss():
			check(is_equal_approx(boss._stun, 2.5) and is_equal_approx(boss._frozen, 2.5) and boss._slow == 5.0 and boss.root_left > 0.0, id + " can be frozen, slowed and rooted")
			check(not boss.draggable() and boss._drift_left == 0.0, id + " is too large for a drag weapon")
			if boss.def.get("rooted", false):
				check(boss._pull_left == 0.0 and boss._knock.is_zero_approx(), id + " stays anchored while controlled")
		else:
			check(boss._stun == 0 and boss._frozen == 0 and boss._slow == 0 and boss.root_left == 0 and boss._pull_left == 0 and boss._drift_left == 0 and boss._knock.is_zero_approx(), id + " cannot be controlled or displaced")
		check(boss.hp < hp_before, id+" still takes damage")
		boss.release()
	for id: String in ["angler", "siren", "kraken_arm"]:
		coast.spawn_zombie(id,at)
		var actor: Zombie = coast.zombies.back()
		actor.set_physics_process(false)
		actor._current_anim = "m_bite" if id == "angler" else "m_song" if id == "siren" else "m_slam"
		actor.mesenlla_warning = true
		actor._animate_custom(0.01,0)
		actor._animate_custom(0.8,0)
		actor.mesenlla_warning = false
		actor._animate_custom(1.0/60,0)
		check(float(actor._visual.get_meta("act_t",9)) < 0.02,id+" restarts its strike timer after the tell")
		actor.release()
	var chest: Dictionary = coast.tide.salvage()[0]
	var saved_mode := Game.mode
	var taken: int = chest["taken"]
	var slots := you.slots.duplicate()
	var seen := false
	Game.mode = Game.Mode.SANDBOX
	for i in 20:
		var before := coast.pickups.size()
		seed(7080+i)
		coast.tide._open(chest,you,0)
		if coast.pickups.size() > before:
			seen = true
			break
	check(seen and you.slots == slots,"salvage weapon appears on the ground without replacing any carried weapon")
	check(not coast.tide.salvage_open(chest),"opened chest cannot be reopened in the same ebb")
	chest["taken"] = taken
	Game.mode = saved_mode
	check(ClassDefs.disabled("ferryman") and not ClassDefs.available().has("ferryman"),"Ferryman stays out of selection even when owned")


func _attack_pacing() -> void:
	Game.night_map = "village"
	Game.mode = Game.Mode.NIGHT
	Game.player_class = "infantry"
	Game.quality = 1
	var room := SubViewport.new()
	room.own_world_3d = true
	add_child(room)
	var match_world := World.new()
	room.add_child(match_world)
	match_world.setup(Game.Mode.NIGHT)
	match_world.director.set_process(false)
	var you := match_world.player
	you.set_physics_process(false)
	you.set_process(false)
	you.position = Vector3(0, 0.1, 36)
	for z: Zombie in match_world.zombies.duplicate(): z.release()
	await frames(2)
	# Shared attack pacing leaves room between tells without making a second enemy harmless.
	for i in 2:
		match_world.spawn_zombie("normal", you.position + Vector3(0.7 * i, 0, -1.6))
		match_world.zombies[-1].set_physics_process(false)
		match_world.zombies[-1]._sees = true
		match_world.zombies[-1]._attack_cd = 0.0
	var first := match_world.zombies[0]
	var second := match_world.zombies[1]
	first._combat(you, 1.0, 0.016)
	second._combat(you, 1.0, 0.016)
	check(first.is_warning() and not second.is_warning(), "two enemies cannot start a wind-up together on the same player")
	match_world._attack_windows.clear()
	second._combat(you, 1.0, 0.016)
	check(second.is_warning(), "the second enemy can start when its opening comes")
	you.guard_left = 0.0
	you.root_by_creature(0.1)
	you.stun_by_creature(1.0)
	check(you.rooted_left > 0.0 and you.frozen_left <= 0.0, "a stun cannot chain onto a root")
	you._physics_step(0.11)
	you.stun_by_creature(1.0)
	check(you.frozen_left <= 0.0 and you._status_immune > 0.0, "the player gets a recovery window when the root wears off")
	room.queue_free()
	await frames(2)


## The graphics and speed round after 0.23.5 (22 Dec 2026, DEC-034): each map's baked light belongs to the
## map as it stands, what stands still is merged, bodies are drawn in few pieces and still flash and
## freeze whole, and the benchmark measures without leaving a trace.
func z_flags(z: Zombie) -> int:
	return z.death_flags


func _graphics_round() -> void:
	var was := [Game.night_map, Game.mode, Game.test_map, Game.fort_map, Game.quality, Game.quality_auto]
	# Bodies: at most a dozen draws each, however many pieces they are made of.
	var most := ""
	var worst := 0
	var seen := {}
	for id: String in ZombieDefs.ALL:
		for model: String in ZombieDefs.ALL[id].get("models", []):
			if seen.has(model):
				continue
			seen[model] = true
			var z := Zombie.new(w, model)
			w.add_child(z)
			z.type_id = id
			z.def = ZombieDefs.def_of(id)
			z.visible = true
			var drawn := 0
			for piece: MeshInstance3D in z.find_children("*", "MeshInstance3D", true, false):
				if piece.layers != 0 and piece.is_visible_in_tree():
					drawn += 1
			if drawn > worst and model != "hollow_sovereign":
				worst = drawn
				most = model
			z._flash_on()
			var lit := z._parts.all(func(piece: MeshInstance3D) -> bool: return piece.material_override == Zombie._flash_material)
			z._restore_materials()
			var back := z._parts.all(func(piece: MeshInstance3D) -> bool: return piece.material_override != Zombie._flash_material)
			var covered := true
			for piece: MeshInstance3D in z._visual.find_children("*", "MeshInstance3D", true, false):
				if str(piece.name).begins_with("Worn") or str(piece.name).begins_with("Fused"):
					covered = covered and z._parts.has(piece)
			if not lit or not back or not covered:
				check(false, "%s flashes whole when it is struck, and goes back to its own look" % model)
			z.queue_free()
	check(seen.size() > 60 and worst <= 12, "%d bodies are drawn in few pieces each (%s has the most, %d)" % [seen.size(), most, worst])
	await frames(2)
	# Pieces that follow their pivots: a hound's fused mesh is posed by the bones of its pieces.
	var hound := Zombie.new(w, "brine_hound")
	w.add_child(hound)
	hound.visible = true
	var fuse: RigFuse = null
	for n in hound._visual.find_children("*", "", true, false):
		if n is RigFuse:
			fuse = n
	check(fuse != null and fuse._pieces.size() > 10 and fuse.drawn().size() <= 3 and fuse._pieces.all(func(piece: MeshInstance3D) -> bool: return piece.layers == 0),
		"a hound's %d pieces are drawn as %d" % [fuse._pieces.size() if fuse else 0, fuse.drawn().size() if fuse else 0])
	hound.queue_free()
	# The moon: where it hangs, where its light falls from, and where the water shows it, are one place.
	var falls := Basis.from_euler(World.MOON_TURN * (PI / 180.0)).z
	check(falls.distance_to(World.MOON_DIR) < 0.002, "the moon hangs where its light comes from")
	var water := FileAccess.get_file_as_string("res://assets/shaders/water_light.gdshaderinc")
	check(water.contains("vec3(%.4f, %.4f, %.4f)" % [World.MOON_DIR.x, World.MOON_DIR.y, World.MOON_DIR.z]), "and the water's glitter lies under it")
	# Every map: its light was baked from the map as it is now, and what stands still is merged.
	for place: String in ["village", "fort", "mists", "mesenlla", "bastion", "vael", "lantern_road", "fontanova", "thalys", "selvaria", "campanara", "astravale", "gelmar", "rodamon", "endins", "tornada", "titella"]:
		var file := "res://maps/%s.tscn" % place
		Game.quality = 0
		Game.mode = LightBake.mode_of(file)
		Game.night_map = place
		Game.fort_map = place
		Game.test_map = file
		var m := World.new()
		add_child(m)
		m.setup(Game.mode)
		var bake: LightBake = load(LightBake.path_of(file)) if ResourceLoader.exists(LightBake.path_of(file)) else null
		check(bake != null and bake.fits(m),
			"%s's baked light is of the map as it stands (else run: python3 tools/bake_light.py %s)" % [place, place])
		if bake and place == "village":
			var solid := m._body.get_child(m._body.get_child_count() / 2) as Node3D
			solid.position.x += 1.5
			check(not bake.fits(m), "and a thing moved a step on the map is noticed")
			solid.position.x -= 1.5
		check(LightBake._held.size() >= 3 and LightBake._floor != null and LightBake.current == bake, "%s's light is in use" % place)
		if m.lamps.size() >= LightBake.FEW:
			# Lamplight: baked bright by its lamps and dark away from them, and no live light doubles it.
			LightBake.set_lamps(1.0)
			var lit := 0
			for lamp: Array in m.lamps:
				var by_it: Vector3 = lamp[0] + Vector3(0.6, -1.0, 0.6)
				if (LightBake.at(by_it, m.terrain.ground_height(by_it.x, by_it.z))[2] as Color).get_luminance() > 0.03:
					lit += 1
			var doubled := m.find_children("*", "OmniLight3D", true, false).any(func(l: OmniLight3D) -> bool:
				return l.light_cull_mask & StaticBatch.STILL != 0 and m.lamps.any(func(k: Array) -> bool: return (k[0] as Vector3).distance_to(l.global_position) < 0.4))
			check(LightBake._held.size() >= 5 and lit >= m.lamps.size() * 0.7 and not doubled, "%s's lamps light it from the bake, once (%d of %d)" % [place, lit, m.lamps.size()])
		if place == "fort":
			# No way in while the gates are shut: a search must not look over the whole map for one.
			var out_there := Vector3(Fort.HALF + 9.0, 0, 4.0)
			var t0 := Time.get_ticks_usec()
			var way := PackedVector3Array()
			for i in 5:
				way = m.grid.path(out_there, Vector3(6, 0, 3))
			var took := (Time.get_ticks_usec() - t0) / 5000.0
			check(took < 25.0 and not way.is_empty() and not m.fort.inside(way[-1]), "a walker shut out of the Fort stops at its wall, without searching the map (%.1f ms)" % took)
			# Shut in by its walls it is a land apart: the way there is looked up, not searched for again and again (LL-124).
			t0 = Time.get_ticks_usec()
			for i in 20:
				m.grid.path(out_there, Vector3(6, 0, 3))
			check((Time.get_ticks_usec() - t0) / 20000.0 < 4.0, "and asking again costs next to nothing (%.2f ms)" % ((Time.get_ticks_usec() - t0) / 20000.0))
			m.fort._set_closed(m.fort.gates[1], false)
			way = m.grid.path(out_there, Vector3(6, 0, 3))
			check(not way.is_empty() and m.fort.inside(way[-1]), "and walks in once a gate is open")
		var loose := 0
		var gathered := 0
		for n in m.get_children():
			if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).mesh.get_surface_count() == 1 and (n as MeshInstance3D).mesh.surface_get_material(0) == StaticBatch.still():
				gathered += 1
			elif n.get_class() == "MultiMeshInstance3D" and (n as MultiMeshInstance3D).visibility_range_end == 0.0 and (n as MultiMeshInstance3D).visibility_range_begin == 0.0 and n.has_meta(Models.PLACES):
				loose += 1
		check(gathered > 0 and loose <= 12, "%s's pieces are merged (%d meshes, %d scatters left)" % [place, gathered, loose])
		m.queue_free()
		await frames(2)
	# Falls: the way of the blow, further from a heavy one, and the same on every phone.
	var fallen: Array[Zombie] = []
	for knock: float in [1.0, 6.0]:
		var z := Zombie.new(w, "clever")
		w.add_child(z)
		z.type_id = "normal"
		z.def = ZombieDefs.def_of("normal")
		z._blow = Vector3(1, 0, 0) * knock
		z.death_flags = z._throw_bits()
		z._thrown_by_flags()
		fallen.append(z)
	check(fallen[1]._thrown.length() > fallen[0]._thrown.length() * 3.0 and fallen[1]._lift > 0.5 and fallen[0]._lift == 0.0, "a heavy blow carries a body off its feet; a light one only turns it")
	check(fallen[1]._thrown.normalized().dot(Vector3.RIGHT) > 0.98 and (z_flags(fallen[1]) & 0xff) == 0, "and it falls the way it was struck, as told to every phone in the death's own flags")
	for z in fallen: z.queue_free()
	# Rain wets the world, slowly.
	if w.weather:
		var was_kind := w.weather.kind
		w.weather.kind = Weather.Kind.RAIN
		w._wet = 0.0
		var was_now := w.now
		w.now = maxf(w.now, 10.0)
		for i in 30: w._tick_wet()
		check(w._wet > 0.1 and w._wet < 0.9, "rain wets the ground a little at a time (%.2f)" % w._wet)
		w.weather.kind = was_kind
		w.now = was_now
		w._wet = 0.0
	# The benchmark.
	var times := PackedFloat32Array()
	for i in 200:
		times.append(50.0 if i < 2 else 10.0)
	var sum := Bench.summary("village", 1, 1234, times, 200.0 * 150.0, 200.0 * 90000.0, 200.0 * 4.0)
	check(is_equal_approx(sum["fps"], 96.2) and is_equal_approx(sum["low"], 20.0) and sum["draws"] == 150 and is_equal_approx(sum["game_ms"], 4.0), "the benchmark's sums are right (%s)" % sum)
	Game.quality = 2
	Game.quality_auto = true
	Game.night_map = "mists"
	Game.test_map = ""
	Game.mode = Game.Mode.MENU
	var kept := FileAccess.get_file_as_bytes(Bench.FILE) if FileAccess.file_exists(Bench.FILE) else PackedByteArray()
	var gains := [Game.doubloons]
	var bench := Bench.new()
	bench.sample = 0.4
	bench.places = ["village"]
	add_child(bench)
	await bench.run([0])
	var result := Bench.saved()
	check(result.get("rows", []).size() == 1 and float(result["rows"][0]["fps"]) > 0.0 and Bench.as_text(result).contains("The Village, Low"), "the benchmark measures a map and keeps what it found")
	check(Game.quality == 2 and Game.quality_auto and Game.night_map == "mists" and Game.test_map == "" and Game.mode == Game.Mode.MENU and gains == [Game.doubloons], "and leaves the settings and the purse as they were")
	bench.queue_free()
	if kept.is_empty():
		DirAccess.remove_absolute(Bench.FILE)
	Game.night_map = was[0]
	Game.mode = was[1]
	Game.test_map = was[2]
	Game.fort_map = was[3]
	Game.quality = was[4]
	Game.quality_auto = was[5]
	Game.apply_quality()
	await frames(2)


## One field of a protocol buffer, as Android writes a crash's record.
func _field(number: int, value: Variant) -> PackedByteArray:
	var out := PackedByteArray()
	var body := PackedByteArray()
	if value is int:
		_put_whole(out, number << 3)
		_put_whole(out, value)
		return out
	body = (value as String).to_utf8_buffer() if value is String else value
	_put_whole(out, number << 3 | 2)
	_put_whole(out, body.size())
	out.append_array(body)
	return out


func _put_whole(out: PackedByteArray, v: int) -> void:
	while v >= 128:
		out.append(v & 127 | 128)
		v >>= 7
	out.append(v)


## What the game can say after it closed by itself (CrashReport), and the sounds that may have been why (LL-105).
func _after_a_crash() -> void:
	var frame := _field(1, 0x2ab31c) + _field(4, "AudioServer::_mix_step") + _field(5, 36) + _field(6, "/data/app/x/lib/arm64/libgodot_android.so")
	var thread := _field(1, 4711) + _field(2, "AudioTrack") + _field(4, frame) + _field(4, _field(1, 16) + _field(6, "/system/lib64/libc.so"))
	var record := _field(6, 4711) + _field(10, _field(1, 11) + _field(2, "SIGSEGV") + _field(4, "SEGV_MAPERR") + _field(9, 0x10)) + _field(14, "gone") + _field(16, _field(1, 12) + _field(2, _field(2, "main"))) + _field(16, _field(1, 4711) + _field(2, thread)) + _field(20, 495)
	var said := CrashReport.tombstone(record)
	check(said == "signal SIGSEGV SEGV_MAPERR at 10\nabort: gone\nran for 495 s\nthreads: 2\nthread AudioTrack\n#00 2ab31c libgodot_android.so (AudioServer::_mix_step+36)\n#01 10 libc.so", "a crash's record is read: what broke, for how long it had run, and where")
	check(CrashReport.tombstone(record.slice(0, record.size() - 9)) != "" and CrashReport.tombstone(PackedByteArray([255, 255, 255])) == "threads: 0", "and half a record breaks nothing")
	check(CrashReport.went_wrong({"reason": 5, "importance": 400}) and not CrashReport.went_wrong({"reason": 10, "importance": 100}) and not CrashReport.went_wrong({"reason": 3, "importance": 400}) and CrashReport.went_wrong({"reason": 3, "importance": 100}),
		"leaving the game is no crash, nor is Android clearing it away unused")
	check(CrashReport.exits().is_empty(), "off Android there is nothing to ask")
	var odd: Array[String] = []
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd"):
			for line in FileAccess.get_file_as_string("res://scripts/" + file).split("\n"):
				var code := line.split("#")[0]
				if "AudioStreamPlayer3D" in code or "set_volume_linear" in code:
					odd.append(file)
	check(odd.is_empty(), "no sound that moves its own volume while it plays: %s" % ", ".join(odd))
	# What closed the game on Mario's phone after eight minutes (LL-110): smoothed edges, on Android, in a view that is
	# scaled, glows or is graded. Only three places may ask for them: the game's own view, the models on their stands, and the game room's.
	check(Game.smooth_edges(1, "Android") == Viewport.MSAA_DISABLED and Game.smooth_edges(2, "Android") == Viewport.MSAA_DISABLED and Game.smooth_edges(2, "iOS") == Viewport.MSAA_2X and Game.smooth_edges(0, "iOS") == Viewport.MSAA_DISABLED,
		"edges are never smoothed on Android, where Godot 4.7 loses memory by it")
	odd.clear()
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and not file in ["game.gd", "model_view.gd", "room_crew.gd"] and "msaa_3d" in FileAccess.get_file_as_string("res://scripts/" + file):
			odd.append(file)
	var stand := ModelView.new(Vector2(64, 64))
	var stand_view := stand.find_children("*", "SubViewport", true, false)[0] as SubViewport
	var stand_air := (stand_view.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	check(odd.is_empty() and stand_view.scaling_3d_scale == 1.0 and not stand_air.glow_enabled and not stand_air.adjustment_enabled and not stand_air.ssao_enabled,
		"and the models' stands ask for them with no scale, glow or grade: %s" % ", ".join(odd))
	var crew := RoomCrew.new()
	check(crew._view.scaling_3d_scale == 1.0 and not crew._env.glow_enabled and not crew._env.adjustment_enabled and not crew._env.ssao_enabled, "nor does the game room's")
	crew.free()
	stand.free()
	# Two costs found on the way (LL-108): the block all shaders share, written every frame, and shapes
	# that take a graphics buffer each time they are drawn, in what is drawn again every frame.
	odd.clear()
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd") or file in ["shared_look.gd", "ink.gd"]:
			continue
		var code := FileAccess.get_file_as_string("res://scripts/" + file)
		if "global_shader_parameter_set" in code or "set_instance_shader_parameter" in code:
			odd.append(file)
		if file in ["hud.gd", "astra_hud.gd", "map_panel.gd", "world_atlas.gd", "place_vista.gd", "tree_panel.gd", "icons.gd", "spectator_view.gd"]:
			for shape: String in ["circle", "arc", "polyline", "polygon", "colored_polygon", "style_box", "dashed_line", "multiline"]:
				if "draw_%s(" % shape in code:
					odd.append("%s (draw_%s)" % [file, shape])
	check(odd.is_empty(), "nothing writes what all shaders share but SharedLook, and what is drawn every frame leaves no buffers: %s" % ", ".join(odd))
	SharedLook.flush()
	var was := SharedLook.writes
	for i in 60: # (a second of a lamp-lit night, as World and the hand tell it)
		SharedLook.put("lamp_level", 0.8 + 0.004 * sin(i))
		SharedLook.put("rim_light", Vector3(0.2, 0.2, 0.3) + Vector3.ONE * 0.002 * cos(i))
		SharedLook.tick()
	check(SharedLook.writes <= was + 1, "a steady night writes it no more than once (%d)" % (SharedLook.writes - was))
	var volumes := Sfx._music.map(func(p: AudioStreamPlayer) -> float: return p.volume_db)
	for i in 30:
		Sfx._process(0.05)
	check(Sfx._music.map(func(p: AudioStreamPlayer) -> float: return p.volume_db) == volumes, "the music fades by its channels, its own volume untouched")


## Castles and towers, which no fog hides by night, take the morning's own haze: its colour, and as thick (LL-160).
func _morning() -> void:
	for dawn: float in [0.0, 0.5, 0.75, 1.0]:
		w._sky_value = -1.0
		w._apply_sky(dawn)
		SharedLook.flush()
		var haze: Vector4 = SharedLook._shown["dawn_air"]
		var air := w._env.fog_light_color
		check(Vector3(haze.x - air.r, haze.y - air.g, haze.z - air.b).length() < 0.02 and absf(haze.w / World.HAZE_SCALE - w._env.fog_density * smoothstep(0.1, 0.8, dawn)) < 0.001, "the stone is in the same haze as the land, at %.2f of the dawn (%s, %s)" % [dawn, haze, air])
	w._sky_value = -1.0
	w._apply_sky(0.0)
	SharedLook.flush()


## The Map Upgrades of the Archipelagos (IslandAid), each at its highest level.
func _island_aid() -> void:
	var was_map := Game.night_map
	var was_fort := Game.fort_map
	var was_mode := Game.mode
	for map: String in IslandAid.BY_MAP:
		var item: Dictionary = ShopDefs.ITEMS[IslandAid.BY_MAP[map]]
		check((item["levels"] as Array).size() == 4 and (item["words"] as Array).size() == 4 and Icons.exists(str(item["icon"])), "%s: four levels, each with its words and its icon" % item["name"])
		IslandAid.tried = 4
		var forts := ["thalys", "gelmar", "rodamon"]
		Game.mode = Game.Mode.FORT if map in forts else Game.Mode.NIGHT
		Game.night_map = map if map not in forts else "village"
		Game.fort_map = map if map in forts else "thalys"
		var space := SubViewport.new()
		space.own_world_3d = true
		add_child(space)
		var isle := World.new()
		space.add_child(isle)
		isle.setup(Game.mode)
		IslandAid.tried = 0
		isle.player.guard_left = 99999.0
		var aid := isle.aid
		if aid == null:
			check(map == "campanara" and isle.aided(IslandAid.GUILD, 4) and not isle.aided(IslandAid.KEEPERS, 1), "%s is helped" % map)
		else:
			check(aid.level == 4 and aid.id() == IslandAid.BY_MAP[map], "%s is helped, at Level 4" % map)
			var p := isle.player
			match map:
				"fontanova":
					check(aid.springs.size() == 3 and aid.springs.all(func(s: Vector3) -> bool: return s.y >= IslandAid.DRY and not isle.terrain.in_water(s.x, s.z)), "three springs, all on dry land: %s" % str(aid.springs))
					p.global_position = aid.springs[1] + Vector3(2, 0.2, 0)
					p.hp = 20.0
					aid._mend(p, 1.0)
					check(is_equal_approx(p.hp, 20.0 + IslandAid.SPRING_HEAL), "a spring mends whoever stands by it")
					var before := isle.pickups.size()
					aid._tribute(aid.springs[1] + Vector3(6, 0, 0))
					check(isle.pickups.size() == before + 3, "an altar held pays three things")
				"thalys":
					aid._man_the_gates()
					check(aid.archers.size() >= isle.fort.gates.size() and aid.archers.all(func(a: Dictionary) -> bool: return a["ally"] != null and ((a["ally"] as Ally).hand == "longbow" or a["perch"] == Vector3.INF)), "an archer with a Long Bow on every gate")
					isle.fort.gates[0]["hp"] = 100.0
					aid._mend_in = 0.0
					aid._basket_in = 0.0
					var there := isle.pickups.size()
					aid._militia(0.1)
					check(is_equal_approx(float(isle.fort.gates[0]["hp"]), 100.0 + IslandAid.MEND) and isle.pickups.size() == there + 1, "the militia mends the gates, and leaves a basket")
				"selvaria":
					aid._wardens()
					check(aid.archers.size() == IslandAid.LODGE_HUNTERS and aid.hides(1, SelvaHunt.HORN_EVERY + 5.0) and not aid.hides(1, SelvaHunt.HORN_EVERY + IslandAid.HIDE + 1.0) and not aid.hides(0, 3.0), "two hunters at the lit lodge, and a while unseen after each horn")
		await frames(4)
		isle.queue_free()
		space.queue_free()
		await frames(3)
	Game.night_map = was_map
	Game.fort_map = was_fort
	Game.mode = was_mode
