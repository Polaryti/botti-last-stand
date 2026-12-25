extends RefCounted
## The buttons and the effects bar tell the truth (DEC-057, LL-133, LL-134): a button that looks dark does
## nothing when pressed, a lit one does something, a wait is counted on it; and no effect shows a number
## that stands still. Every class, profession and Class Upgrade. Run by tests/dev_features.gd (ONLY=bars).

var t: Node


func _init(suite: Node) -> void:
	t = suite


func run() -> void:
	var was := [Game.player_class, Game.night_map, Game.owned_items.duplicate(), Game.switched_off.duplicate()]
	Game.owned_items.clear()
	await _buttons()
	await _effects()
	Game.player_class = was[0]
	Game.night_map = was[1]
	Game.owned_items = was[2]
	Game.switched_off = was[3]


func _world() -> World:
	Game.mode = Game.Mode.NIGHT
	Game.night_map = "village"
	var space := SubViewport.new()
	space.own_world_3d = true
	t.add_child(space)
	var w := World.new()
	space.add_child(w)
	w.setup(Game.Mode.NIGHT)
	w.director.running = false
	for z: Zombie in w.zombies.duplicate():
		z.release()
	return w


## All that a press can change.
func _state(p: Player) -> Array:
	return [roundf(p.mana * 100.0), p.art_cd_left > 0.0, p.path_art_cd_left > 0.0, p.burst_cd_left > 0.0, p._cast_kind, p.arrows, p.trap_charges,
		p.shadow_kills, p.souls, p._leap_t >= 0.0, p.spirit_left > 0.0, p.aiming_art, p.capstone.size(), p.capstone.get("element"), p.command_target_ready]


func _press(p: Player, id: String) -> void:
	match id:
		"art":
			if p.press_art_button():
				p.art_release()
		"path_art": p.use_path_art()
		"burst": p.use_burst()


func _buttons() -> void:
	var asked := [false]
	for cls: String in ClassDefs.ALL:
		for spec in 3:
			var item := ""
			for owned in [false, true]:
				if owned:
					for id: String in ShopDefs.ITEMS:
						var d: Dictionary = ShopDefs.ITEMS[id]
						if d.get("class", "") == cls and d.has("art") and AbilityData.tree(cls)["specs"].size() > spec and d.get("spec", "") == AbilityData.tree(cls)["specs"][spec]["id"]:
							item = id
					if item == "":
						continue
					Game.owned_items[item] = true
				Game.player_class = cls
				var w := _world()
				var p := w.player
				p.guard_left = 9999.0
				p.points = ClassDefs.MAX_LEVEL - 1
				if not p.rig:
					for step in ClassDefs.MAX_LEVEL - 1:
						p.choose_ability(step, spec if step == Player.CORE_STEPS else 0)
				p.level = ClassDefs.MAX_LEVEL
				p.command_target_requested.connect(func() -> void: asked[0] = true)
				await t.frames(2)
				p.set_physics_process(false)
				var name := "%s %s%s" % [cls, p.spec_id, (" with " + item) if owned else ""]
				# Poor and alone.
				p.mana = 0.0
				p.arrows = 0
				var lied: Array[String] = []
				for id: String in ["art", "path_art", "burst"]:
					if (id == "art" and not p.has_art()) or (id == "path_art" and not p.has_path_art()) or (id == "burst" and not p.has_burst()):
						continue
					var dark := AbilityGate.held(p) or AbilityGate.wait(p, id).x > 0.0 or not AbilityGate.need(p, id).is_empty()
					var before := _state(p)
					_press(p, id)
					if dark and _state(p) != before:
						lied.append(id + " dark, and did something")
					_rest(p)
				# With all it takes, and an enemy a step ahead, ill already.
				p.mana = p.max_mana()
				p.arrows = 30
				p.trap_charges = 2
				p.shadow_kills = Player.SHROUD_KILLS
				w.spawn_zombie("normal", p.global_position - p.global_basis.z * 2.2)
				await t.frames(2)
				for z: Zombie in w.zombies:
					z.set_physics_process(false)
					z.global_position = p.global_position - p.global_basis.z * 2.2
					z.poison_left = 5.0
					z._poison_dps = 1.0
				for id: String in ["art", "path_art", "burst"]:
					if (id == "art" and not p.has_art()) or (id == "path_art" and not p.has_path_art()) or (id == "burst" and not p.has_burst()):
						continue
					var dark := AbilityGate.held(p) or AbilityGate.wait(p, id).x > 0.0 or not AbilityGate.need(p, id).is_empty()
					var before := _state(p)
					asked[0] = false
					_press(p, id)
					var did: bool = _state(p) != before or asked[0]
					if dark == did:
						lied.append("%s %s, and %s" % [id, "dark" if dark else "lit", "did something" if did else "did nothing"])
					# While it waits, it is dark, counts, and a press spends nothing.
					p._cast_kind = ""
					if id == "art" and p.art_cd_left > 0.0 or id == "path_art" and p.path_art_cd_left > 0.0 or id == "burst":
						if ProfessionCapstone.follow_up(p, id == "path_art").is_empty() and p.spirit_left <= 0.0:
							var wait := AbilityGate.wait(p, id)
							before = _state(p)
							_press(p, id)
							if wait.x <= 0.0 or wait.x > wait.y + 0.01 or _state(p) != before:
								lied.append("%s waiting: %s" % [id, wait])
					_rest(p)
				t.check(lied.is_empty(), "%s: its buttons tell the truth %s" % [name, "; ".join(lied)])
				w.get_parent().queue_free()
				Game.owned_items.erase(item)
				await t.frames(1)


func _rest(p: Player) -> void:
	p._cast_kind = ""
	p._cast_left = 0.0
	p.art_cd_left = 0.0
	p.path_art_cd_left = 0.0
	p.burst_cd_left = 0.0
	p.cancel_art_aim()
	p._leap_t = -1.0


func _find(p: Player, icon: String) -> Dictionary:
	for e: Dictionary in p.status_effects():
		if e["icon"] == icon:
			return e
	return {}


func _effects() -> void:
	Game.player_class = "infantry"
	var w := _world()
	var p := w.player
	await t.frames(2)
	p._act({"do": "buff", "key": "try", "stat": "speed", "val": 0.3, "secs": 3.0}, {})
	await t.frames(30)
	var e := _find(p, "boot+up")
	t.check(not e.is_empty() and float(e["left"]) > 1.0 and not e["here"], "an effect that runs out counts its seconds")
	# Something held for good, given again each step: never a number, from the first step to the last.
	var numbers := 0
	var seen := 0
	for i in 90:
		for stat: String in ["melee_damage", "ranged_damage", "spell_damage"]:
			p.keep_buff("astra_" + stat, stat, 0.2)
		await t.frames(1)
		for one: Dictionary in p.status_effects():
			if (one["icon"] as String).begins_with("sword") or (one["icon"] as String).begins_with("arrow") or (one["icon"] as String).begins_with("staff"):
				seen += 1
				numbers += 1 if float(one["left"]) >= 0.0 else 0
	t.check(seen == 90 and numbers == 0, "an effect held for good is one sign without a number (%d signs, %d numbers in 90 steps)" % [seen, numbers])
	# The same by any way the game has not told the bar about: renewed each step with seconds to spare.
	numbers = 0
	for i in 200:
		p.poison_left = 5.0
		await t.frames(1)
		var shown := float(_find(p, "status_poisoned").get("left", 0.0))
		if i > 160 and shown >= 0.0:
			numbers += 1
	t.check(numbers == 0, "seconds that stand still are not shown")
	await t.frames(20)
	t.check(float(_find(p, "status_poisoned").get("left", -1.0)) > 0.0, "and once they run, they are")
	# A friend's beacon, a mist that heals, a bell: the place's.
	for i in 5:
		p._act({"do": "buff", "key": "beacon_speed", "stat": "speed", "val": 0.1, "secs": 0.3, "here": true}, {})
		p.mending_left = 0.5
		await t.frames(1)
	var places := p.status_effects().filter(func(one: Dictionary) -> bool: return one["here"])
	t.check(places.size() == 2 and places.all(func(one: Dictionary) -> bool: return float(one["left"]) < 0.0), "what a place gives is marked as the place's (%d)" % places.size())
	await t.frames(180)
	t.check(p.status_effects().filter(func(one: Dictionary) -> bool: return one["here"]).is_empty(), "and is gone when you leave it")
	w.get_parent().queue_free()
	await t.frames(1)
