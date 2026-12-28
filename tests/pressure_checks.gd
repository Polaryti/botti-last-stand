extends RefCounted
## The night presses, climbs, and always finds you (DEC-071); nobody is safe by a wall nor on top of anything (DEC-074); every
## map has its card (DEC-072); the sky never jumps, and each map ends with a sound of its own (DEC-073). ONLY=pressure.

var t: Node


func _init(suite: Node) -> void:
	t = suite


func check(ok: bool, what: String) -> void:
	t.check(ok, what)


func run() -> void:
	var was := [Game.player_class, Game.night_map, Game.difficulty]
	Game.player_class = "infantry"
	_words()
	await _village()
	Game.player_class = was[0]
	Game.night_map = was[1]
	Game.difficulty = was[2]


func _words() -> void:
	for id: String in Places.ORDER:
		if id == "titella":
			continue
		var lines: Array = MapBrief.ALL.get(id, [])
		check(lines.size() in [1, 2, 3] and lines.all(func(l: Array) -> bool: return Icons.glyph(l[0]) != null and str(l[1]).length() < 48 and str(l[2]).length() < 72), "%s says what is particular to it, in a few short lines" % id)
	for id: String in Places.ORDER + ["lantern_road"]:
		if id in ["campanara", "astravale", "endins", "tornada"]:
			continue # (the Great Peal, and the wars' own)
		var sound := str(World.ENDINGS.get(id, ""))
		check(Sfx.NAMES.has(sound) and Net.SOUNDS.has(sound), "%s ends with a sound of its own" % id)


func _village() -> void:
	Game.mode = Game.Mode.NIGHT
	Game.night_map = "village"
	var space := SubViewport.new()
	space.own_world_3d = true
	t.add_child(space)
	var w := World.new()
	space.add_child(w)
	w.setup(Game.Mode.NIGHT)
	var d := w.director
	d.set_process(false)
	d.running = false
	await t.frames(5)
	# The climb.
	var at := func(difficulty: int, share: float, company: int) -> int:
		Game.difficulty = difficulty
		d.elapsed = d.match_length() * share
		d.pressure.company = company
		return d.target_population()
	for level in 3:
		var last := 0
		var steps: Array[int] = []
		for k in 11:
			var now: int = at.call(level, k / 10.0, 1)
			steps.append(now - last)
			last = now
		check(steps[0] >= 5 and steps.slice(1).all(func(s: int) -> bool: return s >= 0 and s <= 3), "the crowd is there from the first, and grows bit by bit to the end, with no rush in it (%s)" % str(steps))
	check(at.call(0, 0.5, 1) < at.call(1, 0.5, 1) and at.call(1, 0.5, 1) < at.call(2, 0.5, 1), "the harder the game, the more of them")
	check(at.call(1, 0.5, 1) < at.call(1, 0.5, 2) and at.call(1, 0.5, 2) < at.call(1, 0.5, 3), "the more of you, the more of them")
	check(at.call(2, 1.0, 4) <= NightPressure.MOST, "and never more than a phone can carry")
	var might := func(heat: float) -> float:
		var sum := 0.0
		for i in 600:
			sum += ZombieDefs.strength(ZombieDefs.pick_roamer(600.0, "vael", heat))
		return sum / 600.0
	seed(11)
	check(might.call(1.0) > might.call(0.0) * 1.2, "and the later and the harder, the stronger the kinds that come")
	# It finds you.
	Game.difficulty = 1
	d.pressure.company = 0
	d.elapsed = 200.0
	for z: Zombie in w.zombies.duplicate():
		z.release()
	var p := w.player
	p.guard_left = 9999.0
	var sent := d.pressure.send(p)
	check(sent >= 2 and w.zombies.filter(func(z: Zombie) -> bool: return z.sought == p and z.is_hunting()).size() == sent, "somebody left alone has a party sent for them, that knows where they are (%d)" % sent)
	check(w.zombies.all(func(z: Zombie) -> bool: return z.position.distance_to(p.global_position) > 17.0), "and it does not rise beside them")
	p.invis_left = 5.0
	check(not d.pressure.findable(p), "nothing finds the unseen")
	p.invis_left = 0.0
	for z: Zombie in w.zombies.duplicate():
		z.release()
	var far := w.spawn_point_near(p.global_position, 40.0, 60.0)
	w.spawn_zombie("normal", far)
	var one: Zombie = w.zombies.back()
	one.drifts = true
	var next := d.pressure.drift(one)
	check(next != Vector3.INF and next.distance_to(p.global_position) < far.distance_to(p.global_position) - 5.0, "one with nothing better to do makes for you, and not round where it rose")
	one.release()
	# By a wall, and on top of things.
	var inside := Vector3(-19.1, 0.0, 10.3) # against the inner wall of a house
	var foot := w.footing(inside)
	check(w.grid.is_free(w.grid.to_cell(foot)) and not w.walled(inside + Vector3.UP, foot + Vector3.UP, 1 | Terrain.LAYER), "whoever leans on a wall is gone for on their own side of it")
	var roof := Vector3(-16.5, 3.25, 14.5)
	check(w.out_of_reach(roof), "the roof of a house is out of reach")
	p.guard_left = 9999.0
	p.global_position = roof + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	for i in 60 * 6:
		await t.get_tree().physics_frame
		if i > 30 and p.is_on_floor() and not w.out_of_reach(p.global_position):
			break
	check(not w.out_of_reach(p.global_position) and p.global_position.y < 2.0, "and nobody stays on it (%s)" % str(p.global_position.snappedf(0.1)))
	check(not w.out_of_reach(w.start_spots[0] if not w.start_spots.is_empty() else Vector3.ZERO), "the ground never is")
	# The sky.
	d.running = true
	w._dawn_clock = -1.0
	w._dawn_seen = 0.0
	d.elapsed = d.match_length() - 60.0
	var before := w._dawn_now(0.15)
	w._dawn_seen = 0.45 # (as a boss had held it)
	var jump := 0.0
	var last_seen := 0.45
	for i in 400:
		d.elapsed += 0.15
		var now := w._dawn_now(0.15)
		jump = maxf(jump, now - last_seen)
		last_seen = now
	check(before > 0.5 and jump < 0.01 and last_seen > 0.98, "when a boss falls early the day comes little by little, and is whole as the night ends (%.3f a step, %.2f)" % [jump, last_seen])
	d.running = false
	space.queue_free()
	await t.frames(2)
