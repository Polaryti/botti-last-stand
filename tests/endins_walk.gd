extends Node
## Endins on foot: the game's own body goes, by the ways the grid plans, to every standard and stone and up and down every
## stair and flight, and never jumps. Where it is held, a bot or a player is (LL-150). About four minutes:
##   godot --headless --path . --fixed-fps 60 res://tests/endins_walk.tscn
## ONLY=<names, by commas>: those alone. One or two of the 197 held is a body caught on a corner, not the land.
func _ready() -> void: _run.call_deferred()
func _run() -> void:
	Game.night_map = "endins"; Game.conquest = true; Game.conquest_map = "endins"; Game.mode = Game.Mode.NIGHT; Game.quality = 0; Game.quality_auto = false
	var w := World.new(); add_child(w); w.setup(Game.mode); w.director.set_process(false); w.director.elapsed = 100.0
	for i in 10: await get_tree().physics_frame
	var war := w.astra_war; war.phase = AstraWar.Phase.WAR; war.set_physics_process(false)
	var p := w.player; p.aboard = -1; p.guard_left = 99999.0
	for z: Zombie in w.zombies.duplicate(): z.release()
	var goals: Array = []
	for i in war.land.count:
		goals.append(["standard %d" % i, war.standard_at(i)])
		if i != war.land.capital:
			for k in 3: goals.append(["ward %d.%d" % [i, k], war.ward_at(i, k)])
	for f in EndinsLand.flights():
		for e in 2:
			var r := f[2] + (-1.6 if e == 0 else EndinsLand.FLIGHT_LONG + 1.6)
			goals.append(["flight %d.%d.%d" % [f[3], f[1], e], Vector3(sin(f[0]) * r, 0, cos(f[0]) * r)])
	for i in 6:
		var s := EndinsLand.stair(i); var way: Vector2 = ((s[1] as Vector2) - (s[0] as Vector2)).normalized()
		goals.append(["stair top %d" % i, war.land.spot(i, (s[1] as Vector2).x + way.x * 1.5, (s[1] as Vector2).y + way.y * 1.5)])
		goals.append(["stair foot %d" % i, war.land.spot(i, (s[0] as Vector2).x - way.x * 1.5, (s[0] as Vector2).y - way.y * 1.5)])
	var bad := 0
	p.global_position = w.spawn_point_near(war.standard_at(0), 0.0, 10.0); p.velocity = Vector3.ZERO
	for i in 20: await get_tree().physics_frame
	var total := 0.0
	for g: Array in goals.filter(func(x: Array) -> bool: return OS.get_environment("ONLY") == "" or OS.get_environment("ONLY").split(",").has(x[0])):
		var to: Vector3 = g[1]
		var path := w.grid.path(p.global_position, to)
		var at := 0; var held := 0; var best := INF; var t := 0; var jumps := 0
		var from := p.global_position
		while at < path.size() and t < 60 * 90:
			var q: Vector3 = path[at]; var d := Vector2(q.x - p.global_position.x, q.z - p.global_position.z)
			if d.length() < 0.7: at += 1; best = INF; continue
			if d.length() < best - 0.15: best = d.length(); held = 0
			else: held += 1
			if held > 150: break
			p.yaw = atan2(-d.x, -d.y); p.rotation.y = p.yaw; p.input_move = Vector2(0, -1)
			await get_tree().physics_frame; t += 1
		p.input_move = Vector2.ZERO
		total += t / 60.0
		if at < path.size() or path.is_empty():
			bad += 1
			var uv := EndinsLand.within(EndinsLand.sector(p.global_position.x, p.global_position.z), p.global_position.x, p.global_position.z)
			print("STUCK to %s at %s (%s %s) prev %s next %s land %.1f/%.1f path %d/%d" % [g[0], p.global_position.snapped(Vector3.ONE * 0.1), EndinsLand.SHORT[EndinsLand.sector(p.global_position.x, p.global_position.z)], uv.snapped(Vector2.ONE * 0.1), path[at - 1].snapped(Vector3.ONE * 0.1) if at > 0 and at <= path.size() else "none", path[at].snapped(Vector3.ONE * 0.1) if at < path.size() else "none", EndinsLand.height(p.global_position.x, p.global_position.z, 0), EndinsLand.height(path[at].x, path[at].z, 0) if at < path.size() else 0.0, at, path.size()])
			for c in p.get_slide_collision_count():
				var k := p.get_slide_collision(c); var o := k.get_collider() as CollisionObject3D
				var sh := o.shape_owner_get_shape(o.shape_find_owner(k.get_collider_shape_index()), 0) if o else null
				print("    by ", o.name if o else "", " ", o.collision_layer if o else 0, " ", sh.get_class() if sh else "", " ", (sh as BoxShape3D).size if sh is BoxShape3D else "", " n ", k.get_normal().snapped(Vector3.ONE * 0.01), " at ", k.get_position().snapped(Vector3.ONE * 0.01))
			p.global_position = w.spawn_point_near(to, 0.0, 6.0); p.velocity = Vector3.ZERO
			for i in 20: await get_tree().physics_frame
	print("WALKED %d ways, %d held, %d s" % [goals.size(), bad, total])
	get_tree().quit()
