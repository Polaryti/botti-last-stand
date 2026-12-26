extends Node
## Who never gets here? Sends a crowd from all over a map to its heart, or to a player who stands still, and names whoever
## is held on the way by something its own plan of ways does not know: a rail, a crate, a kerb (LL-138). From the ground
## up it looks like a quiet night, and like a map that is well balanced.
##   MAP=rodamon godot --headless --path . --fixed-fps 60 res://tests/arrive.tscn
## FOE: who is sent (else the map's commonest). MANY: how many at once (40). TURNS: how many times (3). SECS: how long
## they have (70). AT=x,z: where the player stands. Only places joined to the goal are begun from.
const HELD := 1.6 # metres in the last STILL seconds: less, and it is held
const STILL := 14.0
var w: World


func _ready() -> void:
	_run.call_deferred()


func ev(n: String, d: String) -> String:
	var v := OS.get_environment(n)
	return v if v != "" else d


func _run() -> void:
	var map := ev("MAP", "village")
	Game.night_map = map
	Game.fort_map = map
	Game.conquest = Game.CONQUEST_MAPS.has(map)
	if Game.conquest:
		Game.conquest_map = map
	Game.player_class = "infantry"
	Game.quality = 0
	Game.mode = LightBake.mode_of("res://maps/%s.tscn" % map)
	w = World.new()
	add_child(w)
	w.setup(Game.mode)
	for n in 90:
		await get_tree().physics_frame
	w.director.set_process(false)
	w.director.running = false
	if w.land:
		w.land.set_process(false)
	if w.astra_war: # (its ship would carry the player off, and on Endins whoever stands in the day is stone)
		w.astra_war.set_physics_process(false)
		w.astra_war.phase = AstraWar.Phase.WAR
		w.player.aboard = -1
		w.player.global_position = w.astra_war.standard_at(w.astra_war.land.landfall[0])
	if w.inner_sun:
		w.inner_sun.be(InnerSun.SHUT)
	w.player.guard_left = INF
	var goal := w.player.global_position
	if w.fort:
		goal = w.fort.heart_at
		for g: Dictionary in w.fort.gates:
			w.fort.hit_gate(g, 999999.0, g["at"])
	if ev("AT", "") != "":
		var at := ev("AT", "").split(",")
		goal = Vector3(float(at[0]), 0, float(at[1]))
	goal = w.grid.to_world(w.grid.nearest_free(w.grid.to_cell(goal)))
	goal.y = w.ground_at(goal)
	w.player.global_position = goal + Vector3.UP * 0.1
	var foe := ev("FOE", "")
	if foe == "":
		foe = _commonest()
	var joined: Dictionary = w.grid.flood(goal)
	var cells: Array = joined.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var held := {}
	var sent := 0
	for turn in int(ev("TURNS", "3")):
		var them: Array[Zombie] = []
		for tries in 4000:
			if them.size() >= int(ev("MANY", "40")) or cells.is_empty():
				break
			var c: Vector2i = cells[rng.randi() % cells.size()]
			var at := w.grid.to_world(c)
			at.y = w.ground_at(at)
			if Vector2(at.x - goal.x, at.z - goal.z).length() < 9.0 or not w.spawn_zombie(foe, at):
				continue
			var z: Zombie = w.zombies.back()
			z.position = at
			z.set_meta("from", at)
			if w.fort and w.land is RodamonWalk:
				z.fort_gate = 0 if at.z > 26.0 else 1 if at.x < 0.0 else 2
			them.append(z)
		sent += them.size()
		var t := 0.0
		var secs := float(ev("SECS", "70"))
		var marked := false
		while t < secs:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if not marked and t > secs - STILL:
				marked = true
				for z in them:
					if is_instance_valid(z):
						z.set_meta("was", z.position)
			if w.fort == null and int(t * 60.0) % 60 == 0:
				for z in them:
					if z.is_alive() and z.state != Zombie.State.CHASE:
						z._start_chase(goal)
			if w.fort:
				w.fort.heart_hp = 9999.0
		for z in them:
			if not z.is_alive() or z._attack_left > 0.0 or Vector2(z.position.x - goal.x, z.position.z - goal.z).length() < 6.0:
				continue
			if z.position.distance_to(z.get_meta("was")) < HELD:
				var key := Vector2i(roundi(z.position.x / 2.0), roundi(z.position.z / 2.0))
				if not held.has(key):
					held[key] = [0, z.position, z.get_meta("from"), z._path[z._path_i] if z._path_i < z._path.size() else Vector3.INF, _by(z.position)]
				held[key][0] += 1
		for z: Zombie in w.zombies.duplicate():
			z.release()
	for key: Vector2i in held:
		var h: Array = held[key]
		print("HELD %s x%d at %s from %s, next %s, by %s" % [map, h[0], (h[1] as Vector3).snapped(Vector3.ONE * 0.1), (h[2] as Vector3).round(), (h[3] as Vector3).snapped(Vector3.ONE * 0.1), h[4]])
	print("ARRIVE %s: %d %s sent, %d places hold one" % [map, sent, foe, held.size()])
	get_tree().quit()


## Of whoever walks, the one the map has most bodies for.
func _commonest() -> String:
	var plan := Game.zombie_pool_plan()
	var best := "normal"
	var most := 0
	for id: String in ZombieDefs.ALL:
		var d: Dictionary = ZombieDefs.ALL[id]
		if d.get("flies", false) or d.get("rooted", false) or d.get("miniboss", false) or d.get("rider", false) or d.get("friend", false):
			continue
		var bodies := 0
		for model: String in d["models"]:
			bodies += int(plan.get(model, 0))
		if bodies > most and w.spawn_zombie(id, w.player.global_position + Vector3(0, 0, 3)):
			best = id
			most = bodies
	for z: Zombie in w.zombies.duplicate():
		z.release()
	return best


func _by(at: Vector3) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.6
	q.shape = ball
	var out: Array = []
	for h: float in [0.7, 1.4]:
		q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * h)
		for hit: Dictionary in w.get_world_3d().direct_space_state.intersect_shape(q, 8):
			var c: CollisionObject3D = hit["collider"]
			if c is Zombie or c is Player:
				continue
			var o := c.shape_find_owner(hit["shape"])
			var shape := c.shape_owner_get_shape(o, 0)
			var line := "%s %s" % [(c.global_transform * c.shape_owner_get_transform(o)).origin.snapped(Vector3.ONE * 0.1), (shape as BoxShape3D).size.snapped(Vector3.ONE * 0.1) if shape is BoxShape3D else shape.get_class()]
			if not line in out:
				out.append(line)
	return out
