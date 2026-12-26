extends Node
## Plays the whole game at random and looks for what breaks: every map, mode, class and profession, with thumbs that press,
## slide, rest and are taken away, menus opened in the middle of a fight, deaths, dawns and the way back to the title.
## What it finds is in the log: a script error, with the last things done ("DO ...") above it (LL-155).
##
## `python3 tools/run_checks.py monkey --case <seed>` plays five short matches, as CI does with seed 1. One of a kind:
## XDG_DATA_HOME=<tmp> godot --headless --path . --fixed-fps 60 res://tests/monkey.tscn -- seed=1 matches=3 secs=60 [map=endins] [class=heavy] [menus=60] [net=coop|ffa|teams|fort|conquest|puppets]
## (net: hosting, with three bots; under `unshare -rn` with `lo` up, for the ports. Rodamón lets its climbers up from below.)

const SKIP := ["quit", "leave", "update", "download", "install", "try again", "delete", "erase", "website", "web", "github"]
const TOGETHER := ["play together", "host", "join", "online", "together", "create", "start", "ready", "leaderboard"]

var m: Node
var rng := RandomNumberGenerator.new()
var opts := {"seed": "1", "matches": "2", "secs": "60", "menus": "60", "map": "", "class": "", "mode": "", "together": "no", "spec": "", "net": ""}
var _spec := 0 # which of the three professions this one takes
var down := {} # finger -> where
var tick := 0


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	rng.seed = int(opts["seed"])
	seed(int(opts["seed"]))
	Engine.max_physics_steps_per_frame = 8
	Game.player_name = "Monkey"
	Game.doubloons = 90000
	for id: String in ClassDefs.ALL:
		if not Game.unlocked.has(id):
			Game.unlocked[id] = true
	m = load("res://scripts/main.gd").new()
	add_child(m)
	await wait(5)
	await menus(int(opts["menus"]))
	for i in int(opts["matches"]):
		await play()
		m.show_menu()
		await between("after match %d" % (i + 1))
		await menus(int(opts["menus"]) / 2)
	print("RESULT: %d checks, %d failures" % [_moments + 1, _wrong.size()])
	Net.leave()
	Sfx.stop_all()
	m.queue_free()
	await wait(3)
	get_tree().quit()


func say(what: String) -> void:
	print("DO ", what)


func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func buttons() -> Array:
	return m.ui_layer.find_children("*", "BaseButton", true, false).filter(func(b: BaseButton) -> bool:
		if not b.is_visible_in_tree() or b.disabled or b.is_queued_for_deletion():
			return false
		var words := label(b).to_lower()
		if SKIP.any(func(s: String) -> bool: return words.contains(s)):
			return false
		return opts["together"] == "yes" or not TOGETHER.any(func(s: String) -> bool: return words == s or words.begins_with(s)))


func label(b: BaseButton) -> String:
	var said := str(b.get("text")) if b.get("text") != null else ""
	if said == "":
		for l: Node in b.find_children("*", "Label", true, false):
			said += (l as Label).text + " "
			break
	return (said.strip_edges() + " " + b.tooltip_text).strip_edges().left(60)


func push(b: BaseButton) -> void:
	say("press '%s' (%s)" % [label(b), b.name])
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	b.pressed.emit()


## The title and every screen from it, for so many presses.
func menus(presses: int) -> void:
	if m.world == null or m.world.mode != Game.Mode.MENU:
		m.show_menu()
	await wait(3)
	for i in presses:
		if m.world and m.world.mode != Game.Mode.MENU:
			say("a match began from the menus")
			await wait(90)
			m.show_menu()
			await wait(3)
		var all := buttons()
		if all.is_empty() or rng.randf() < 0.12:
			say("back")
			if m._back.is_valid() and m._back != m._quit:
				m._back.call()
			else:
				m.show_menu()
		else:
			push(all[rng.randi() % all.size()])
		for s: Node in m.ui_layer.find_children("*", "HSlider", true, false):
			if rng.randf() < 0.1 and (s as Control).is_visible_in_tree():
				(s as HSlider).value = rng.randf_range((s as HSlider).min_value, (s as HSlider).max_value)
		await wait(rng.randi_range(1, 8))
	Game.language = "en"


func play() -> void:
	var mode := Game.Mode.NIGHT
	var ids: Array = ClassDefs.ALL.keys()
	Game.player_class = opts["class"] if opts["class"] != "" else ids[rng.randi() % ids.size()]
	if not Game.unlocked.has(Game.player_class):
		Game.unlocked[Game.player_class] = true
	var places: Array = Game.MAPS.keys() + Game.FORT_MAPS.keys() + Game.CONQUEST_MAPS.keys()
	var place: String = opts["map"] if opts["map"] != "" else places[rng.randi() % places.size()]
	Game.conquest = Game.CONQUEST_MAPS.has(place)
	Game.night_random = false
	Game.fort_random = false
	if Game.FORT_MAPS.has(place) and not Game.MAPS.has(place) or opts["mode"] == "fort":
		mode = Game.Mode.FORT
		Game.fort_map = place
	elif Game.conquest:
		Game.conquest_map = place
	else:
		Game.night_map = place
		if opts["mode"] == "sandbox" or opts["mode"] == "" and rng.randf() < 0.12:
			mode = Game.Mode.SANDBOX
	Game.difficulty = rng.randi_range(0, 2)
	Game.owned_items.clear()
	for id: String in ShopDefs.ITEMS:
		if rng.randf() < 0.6:
			Game.owned_items[id] = true
	if Game.player_class != Magitech.ID:
		for spec: Dictionary in AbilityData.tree(Game.player_class)["specs"]:
			if spec.has("earned"):
				Game.earned_specs[spec["earned"]] = true
	var bench := Game.workshop
	for id: String in Magitech.FRAMES.keys() + Magitech.STYLES.keys() + Magitech.CORES.keys() + Magitech.CARDS.keys():
		bench.owned[id] = true
	bench.frame = Magitech.FRAMES.keys()[rng.randi() % Magitech.FRAMES.size()]
	bench.style = Magitech.STYLES.keys()[rng.randi() % Magitech.STYLES.size()]
	bench.core = Magitech.CORES.keys()[rng.randi() % Magitech.CORES.size()]
	var cards: Array = Magitech.CARDS.keys()
	for i in 30:
		if not bench.deck.is_empty():
			bench.deck.remove_at(rng.randi() % bench.deck.size())
			bench.deck.append(cards[rng.randi() % cards.size()])
	bench.mend()
	_spec = int(opts["spec"]) if opts["spec"] != "" else rng.randi() % 3
	say("MATCH %s mode %d as %s, difficulty %d" % [place, mode, Game.player_class, Game.difficulty])
	if opts["net"] != "": # hosting, with bots for friends or rivals: coop, ffa, teams, fort, conquest, puppets
		if m.world == null or m.world.mode != Game.Mode.MENU:
			m.show_menu()
		var rule: int = {"coop": Net.Rules.COOP, "ffa": Net.Rules.FFA, "teams": Net.Rules.TEAMS, "fort": Net.Rules.FORT, "conquest": Net.Rules.CONQUEST, "puppets": Net.Rules.PUPPETS}[opts["net"]]
		say("host: %d" % Net.host_game())
		Net.set_rules(rule)
		Net.set_bots(3)
		Net.night_map = place
		Net.fort_map = place
		Net.conquest_map = place
		Net.map_random = false
		Net.start_match()
	else:
		m.start_game(mode)
	for i in 600:
		await get_tree().process_frame
		if m.hud and m.hud.visible:
			break
	var frames := int(opts["secs"]) * 60
	var w: World = m.world
	var ends := rng.randi_range(0, 3) # how it ends: death, dawn, given up, given up from the pause
	for i in frames:
		await get_tree().process_frame
		if m.world != w or w == null or not is_instance_valid(w):
			say("the match is over by itself")
			break
		tick = i
		one_moment(w)
		if i % 60 == 59:
			look_over(w)
	down.clear()
	if m.world != w or w == null:
		return
	say("END %d" % ends)
	get_tree().paused = false
	match ends:
		0:
			w.player.guard_left = 0.0
			for i in 20:
				if not w.player.dead:
					w.player.hurt(9999.0, w.player.global_position + Vector3.FORWARD)
				await wait(10)
		1:
			w.director.elapsed = Game.night_length() - 0.5
			await wait(400)
		2:
			m.show_menu()
	await wait(150)
	for i in 12:
		if m.world == w and is_instance_valid(w):
			var all := buttons()
			if all.is_empty():
				break
			push(all[rng.randi() % all.size()])
			await wait(6)
	get_tree().paused = false


## What no error tells of: a number that is not one, somebody under the ground or beyond the land.
var _wrong := {}
func wrong(what: String, more: String) -> void:
	if not _wrong.has(what):
		_wrong[what] = true
		print("FAIL: %s | %s" % [what, more])


var _moments := 0 # looked over
func look_over(w: World) -> void:
	_moments += 1
	var p := w.player
	if not p.global_position.is_finite() or not p.velocity.is_finite():
		wrong("the player's place is no number", str(p.global_position))
	if not is_finite(p.hp) or p.hp > p.max_hp() + 0.6:
		wrong("the player's health is over its most", "%s of %s, %s" % [p.hp, p.max_hp(), p.spec_id])
	if not is_finite(p.mana) or p.mana > p.max_mana() + 0.6 or p.mana < -0.6:
		wrong("the player's Mist is out of its bounds", "%s of %s, %s" % [p.mana, p.max_mana(), p.spec_id])
	if not p.dead and w.map_id != "rodamon" and p.aboard < 0 and p.climbing < 0 and p.global_position.y < w.ground_at(p.global_position) - 1.5 and not w.terrain.has_islands():
		_under += 1
		if _under > 4:
			wrong("the player is under the ground", "%s, ground %.1f" % [p.global_position, w.ground_at(p.global_position)])
	else:
		_under = 0
	for z: Zombie in w.zombies:
		if not z.position.is_finite():
			wrong("a %s's place is no number" % z.type_id, "")
		elif z.is_alive() and not is_finite(z.hp):
			wrong("a %s's health is no number" % z.type_id, "")
		elif z.is_alive() and not z.flies and not z.dormant and not z._airborne and w.map_id != "rodamon" and z.position.y < w.ground_at(z.position) - 2.5:
			wrong("a %s is under the ground" % z.type_id, "%s, ground %.1f" % [z.position, w.ground_at(z.position)])
		if not z.active:
			wrong("a %s that was put away is still counted" % z.type_id, "")
	for a: Ally in w.allies:
		if not a.position.is_finite():
			wrong("a %s's place is no number" % a.kind, "")
	if w.zombies.size() > 140:
		wrong("the crowd is past counting", str(w.zombies.size()))


var _under := 0
func between(where: String) -> void:
	await wait(6)
	print("COUNT %s: %d nodes, %d without a parent, %d objects, %d MB" % [where, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), int(OS.get_static_memory_usage() / 1048576.0)])
	if not is_equal_approx(Engine.time_scale, 1.0):
		wrong("time does not run as it should", str(Engine.time_scale))


func one_moment(w: World) -> void:
	var p := w.player
	var hud: Hud = m.hud
	if p == null or hud == null:
		return
	if get_tree().paused or hud.menu_open:
		if rng.randf() < 0.12:
			var all := buttons()
			if all.is_empty() or rng.randf() < 0.3:
				if m._back.is_valid():
					say("back, in a match")
					m._back.call()
			else:
				push(all[rng.randi() % all.size()])
		return
	if rng.randf() < 0.06:
		touch(hud)
	for f: int in down:
		if rng.randf() < 0.3:
			var e := InputEventScreenDrag.new()
			e.index = f
			e.relative = Vector2(rng.randf_range(-60, 60), rng.randf_range(-30, 30))
			down[f] += e.relative
			e.position = down[f]
			hud._input(e)
	if p.dead:
		return
	if rng.randf() < 0.9 and p.hp < p.max_hp() * 0.4:
		p.hp = p.max_hp()
	if tick % 240 == 200:
		learn(p)
	if rng.randf() < 0.004: # where the fight is
		var foes := w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and not z.flies)
		if not foes.is_empty():
			var z: Zombie = foes[rng.randi() % foes.size()]
			say("go to a %s" % z.type_id)
			p.global_position = z.position + Vector3(1.5, 0.4, 0)
	if rng.randf() < 0.003 and not w.pickups.is_empty():
		var item: Pickup = w.pickups[rng.randi() % w.pickups.size()]
		if is_instance_valid(item):
			say("go to a find: %s" % item.item_id)
			p.global_position = item.global_position + Vector3.UP * 0.3
	if rng.randf() < 0.003:
		var ids: Array = ZombieDefs.ALL.keys()
		var id: String = ids[rng.randi() % ids.size()]
		if w._pools.keys().any(func(k: String) -> bool: return k in ZombieDefs.def_of(id)["models"]):
			say("raise a %s" % id)
			w.spawn_zombie(id, w.grid.to_world(w.grid.nearest_free(w.grid.to_cell(p.global_position + Vector3(5, 0, 5)))))
	if rng.randf() < 0.002:
		w.director.elapsed += 45.0
		say("later: %s" % Game.clock(w.director.elapsed))
	if rng.randf() < 0.0015:
		var arms: Array = WeaponDefs.ALL.keys()
		var arm: String = arms[rng.randi() % arms.size()]
		if WeaponDefs.ALL[arm].get("only", p.class_id) == p.class_id:
			say("weapon %s" % arm)
			p.give_weapon(arm)
	if rng.randf() < 0.0015:
		var kinds: Array = PowerDefs.ALL.keys()
		var power: String = kinds[rng.randi() % kinds.size()]
		if p.can_use_power(power):
			say("power %s" % power)
			p.activate_power(power)
	if rng.randf() < 0.001:
		say("the phone goes to another app")
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	if rng.randf() < 0.0008:
		say("dies")
		p.guard_left = 0.0
		p.hurt(rng.randf_range(20.0, 900.0), p.global_position + Vector3.FORWARD)


func learn(p: Player) -> void:
	if rng.randf() < 0.6:
		p.grant_all_points()
	if p.rig != null:
		for i in 14:
			if p.rig.may_evolve(p):
				var forms: Array = Magitech.evolutions_of(p.rig.frame)
				p.choose_evolution(forms[rng.randi() % forms.size()])
			var deal: Array = p.rig.deal()
			if p.points <= 0 or deal.is_empty():
				break
			p.choose_upgrade(deal[rng.randi() % deal.size()])
		say("fitted: %s %s %s %s" % [p.rig.frame, p.rig.style, p.rig.evo, p.rig.cards])
		return
	var n := 0
	while p.points > 0 and n < 12:
		n += 1
		var step := p.next_step()
		if not p.choose_ability(step, _spec if step == Player.CORE_STEPS else rng.randi() % 3):
			p.choose_ability(step, 0)
	say("learned: %s level %d" % [p.spec_id, p.level])


func touch(hud: Hud) -> void:
	var f := rng.randi_range(0, 3)
	var e := InputEventScreenTouch.new()
	e.index = f
	if down.has(f):
		e.position = down[f]
		if rng.randf() < 0.25:
			e.pressed = true
			e.long_press = true
		else:
			e.canceled = rng.randf() < 0.06
			down.erase(f)
	else:
		e.pressed = true
		var ids: Array = hud._buttons.keys().filter(func(b: String) -> bool: return hud._button_visible(b))
		var at := Vector2(rng.randf() * hud.size.x, rng.randf() * hud.size.y)
		var id: String = ids[rng.randi() % ids.size()] if not ids.is_empty() else ""
		if id in ["pause", "tree", "sandbox"] and rng.randf() < 0.75:
			id = "fire"
		if id != "" and rng.randf() < 0.8:
			at = hud._buttons[id]["pos"]
			if id != "fire":
				say("touch %s" % id)
		elif rng.randf() < 0.5:
			at = Vector2(hud.size.x * 0.2, hud.size.y * 0.7)
		e.position = at
		down[f] = at
	hud._input(e)
