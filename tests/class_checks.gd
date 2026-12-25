extends RefCounted
## What the balance of 24 December 2026 gave the weaker professions (DEC-059) does what its words say. Run by
## tests/dev_features.gd (ONLY=classes).

var t: Node
var w: World
var p: Player


func _init(suite: Node) -> void:
	t = suite


func run() -> void:
	var was := [Game.player_class, Game.night_map]
	await _beacons()
	await _gates()
	await _iron()
	await _trapper()
	await _ascendant()
	await _feast()
	await _deepcaller()
	Game.player_class = was[0]
	Game.night_map = was[1]


## A match with this profession, its left picks up to level 5, and nobody else.
func _play(cls: String, path: String) -> void:
	Game.player_class = cls
	var spec := 0
	while AbilityData.tree(cls)["specs"][spec]["id"] != path:
		spec += 1
	w = load("res://tests/bar_checks.gd").new(t)._world()
	p = w.player
	p.guard_left = 9999.0
	p.points = Player.CORE_STEPS + 1
	for step in Player.CORE_STEPS + 1:
		p.choose_ability(step, spec if step == Player.CORE_STEPS else 0)
	t.check(p.spec_id == path, "%s is chosen" % path)
	await t.frames(2)
	p.set_physics_process(false)


## An enemy that stands where it is put and hardly dies.
func _dummy(at: Vector3) -> Zombie:
	w.spawn_zombie("normal", at)
	var z: Zombie = w.zombies[-1]
	z.set_physics_process(false)
	z.max_hp = 10000.0
	z.hp = 10000.0
	z.global_position = Vector3(at.x, w.ground_at(at), at.z)
	z._mark_time = 0.0
	return z


func _done() -> void:
	w.get_parent().queue_free()
	await t.frames(1)


func _near(a: float, b: float) -> bool:
	return absf(a - b) <= maxf(1.0, b * 0.02)


func _beacons() -> void:
	await _play("cartographer", "star_reader")
	var here := p.global_position
	var z := _dummy(here + Vector3(2, 0, 0))
	var far := _dummy(here + Vector3(CartographerKit.PLANT_RADIUS + 3.0, 0, 0))
	await t.frames(2)
	p.use_art()
	await t.frames(150)
	t.check(z.hp <= 10000.0 - CartographerKit.PLANT_DAMAGE + 1.0 and far.hp == 10000.0, "a beacon planted strikes what is close, and only that (%.0f, %.0f)" % [10000.0 - z.hp, 10000.0 - far.hp])
	for i in 90:
		await t.frames(1)
	z.hp = 10000.0
	z.take_damage(100.0, Vector3.ZERO, 0.0, z.centre())
	t.check(_near(10000.0 - z.hp, 100.0 * (1.0 + CartographerKit.MARK_MORE)), "what a beacon marks takes that much more (%.0f for 100)" % (10000.0 - z.hp))
	await _done()


func _gates() -> void:
	await _play("cartographer", "worlds_traveler")
	var here := p.global_position
	var cfg := CartographerKit.config(p)
	w.plant_beacon(p.net_id(), here + Vector3(0, 0, 6), cfg, 0.0)
	var survey := w.plant_beacon(p.net_id(), here + Vector3(0, 0, -6), cfg, 0.0)
	var z := _dummy(here + Vector3(2, 0, -6))
	survey._lash()
	t.check(_near(10000.0 - z.hp, CartographerKit.LASH_DAMAGE), "a linked gate lashes the nearest enemy, once (%.0f)" % (10000.0 - z.hp))
	z.hp = 10000.0
	z._mark_time = 0.0
	survey._step_out(p, here + Vector3(0, 0, -6))
	t.check(_near(10000.0 - z.hp, SurveyNet.GATE_STRIKE), "whoever comes out of a gate strikes what is close (%.0f)" % (10000.0 - z.hp))
	# A burst goes off around you: a wave on the ground, and not a ball over the whole screen.
	w._blast.visible = false
	w.fx_blast(p.global_position, 4.0, Color.RED)
	var ball := w._blast.visible
	w.fx_blast(p.global_position + Vector3(12, 0, 0), 4.0, Color.RED)
	t.check(not ball and w._blast.visible, "a burst around you is a wave, and one further off a ball of light")
	await _done()


func _iron() -> void:
	await _play("monk", "iron_mountain")
	p.stone_skin = 0.0
	for i in 3:
		p._harden()
	t.check(is_equal_approx(p.stone_skin, 3.0 * Player.SKIN_BLOW * (2.0 if p.has_flag("deep_roots") else 1.0)), "each blow that lands hardens the skin (%.2f after three)" % p.stone_skin)
	for i in 60:
		p._harden()
	t.check(p.stone_skin <= (Player.SKIN_UNMOVED if p.has_flag("unmoved") else Player.SKIN_MAX) + 0.001, "and never past its limit")
	await _done()


func _trapper() -> void:
	await _play("ranger", "trapper")
	var z := _dummy(p.global_position + Vector3(6, 0, 0))
	w.place_trap(p, z.global_position)
	w._spring_trap(w._traps.size() - 1, z, z.global_position)
	t.check(_near(10000.0 - z.hp, p.m("trap_damage")), "a trap strikes with what its text says (%.0f)" % (10000.0 - z.hp))
	z.hp = 10000.0
	z.take_damage(100.0, Vector3.ZERO, 0.0, z.centre())
	t.check(_near(10000.0 - z.hp, 100.0 * (1.0 + AbilityNumbers.SNARED)), "and what it caught takes more from everyone (%.0f for 100)" % (10000.0 - z.hp))
	await _done()


func _ascendant() -> void:
	var had := Game.earned_specs.duplicate()
	Game.earned_specs["adorer_venadora"] = true
	await _play("ascendant", "adorer_venadora")
	Game.earned_specs = had
	t.check(p.max_hp() >= float(ClassDefs.ALL["ascendant"]["hp"]) and is_equal_approx(p.m("damage_taken"), float(ClassDefs.ALL["ascendant"]["damage_taken"])), "an Ascendant takes less from each blow")
	var before := p.attack_interval(p.weapon_def())
	p.pack_left = 5.0
	t.check(is_equal_approx(p.attack_interval(p.weapon_def()), before / (1.0 + AscendantKit.PACK_RATE)), "the Pack strikes faster (%.2f s, was %.2f)" % [p.attack_interval(p.weapon_def()), before])
	await _done()


## Adorer of Pelagros at level 10: every swing of the platter strikes and counts a course (it stopped short of both, LL-155).
func _feast() -> void:
	var had := Game.earned_specs.duplicate()
	Game.earned_specs["adorer_pelagros"] = true
	await _play("ascendant", "adorer_pelagros")
	Game.earned_specs = had
	p.flags["profession_capstone"] = true
	ProfessionCapstone.platter(p)
	var z := _dummy(p.global_position - p.global_basis.z * 2.0)
	await t.frames(2)
	p._cooldown = 0.0
	p.input_fire = true
	p._handle_fire()
	p.input_fire = false
	# Fallen on a ladder or a deck, you come back where you come back.
	p.climbing = 0
	p.aboard = 0
	p.set_meta("ladder_move", [Vector3.ZERO])
	p.dead = true
	p.respawn(p.global_position + Vector3(12, 0, 0))
	t.check(p.climbing == -1 and p.aboard == -1 and not p.has_meta("ladder_move"), "coming back elsewhere lets go of the ladder and the deck")
	t.check(z.hp < 10000.0 and int(p.capstone["courses"]) == 1, "the Feast's platter strikes, and counts a course (%.0f, %d)" % [10000.0 - z.hp, int(p.capstone["courses"])])
	await _done()


func _deepcaller() -> void:
	await _play("tidecaller", "deepcaller")
	var taken: Array[float] = []
	for serpent in 2:
		if serpent == 1:
			p.mana = p.max_mana()
			p.use_art()
			p.set_physics_process(true)
			await t.frames(240)
			p.set_physics_process(false)
			t.check(TidecallerKit.serpent_of(p) != null, "the serpent rises")
		p.guard_left = 0.0
		p.poison_left = 0.0
		p.hp = p.max_hp()
		var from := p.hp
		p.hurt(20.0, p.global_position + Vector3.FORWARD)
		taken.append(from - p.hp)
		p.guard_left = 0.0
	t.check(_near(taken[1], taken[0] * (1.0 - TidecallerKit.SERPENT_GUARD)), "and while it lives its caller is hurt less (%.1f, was %.1f)" % [taken[1], taken[0]])
	await _done()
