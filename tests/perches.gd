extends Node
## Every place on a map where somebody can stand and nothing on foot can reach them (DEC-074): the roof of a stall, a stack
## of crates, a ledge. Sees each surface of the map a body fits on, asks whether an enemy has ground from which its blow
## arrives, and groups what is left.
##   MAP=village [LIST=1] [OUT=<file>] godot --headless --path . res://tests/perches.tscn
## "J": got onto by jumping, step by step, from the ground. "L": only by a leap (the Revenant's, a pole, steam boots).
const STEP := 0.5
const JUMP := 1.22 # what a jump climbs, near enough
const ACROSS := 3.2 # and how far it carries
const LEAP := 4.4
const LEAP_ACROSS := 9.0
var w: World
var space: PhysicsDirectSpaceState3D
var ray := PhysicsRayQueryParameters3D.new()
var body := PhysicsShapeQueryParameters3D.new()


func _ready() -> void: _run.call_deferred()


func _run() -> void:
	var map := OS.get_environment("MAP")
	Game.quality = 1
	Game.conquest = map in Game.CONQUEST_MAPS
	Game.mode = Game.Mode.FORT if Game.FORT_MAPS.has(map) else Game.Mode.NIGHT
	if Game.conquest: Game.conquest_map = map
	elif Game.FORT_MAPS.has(map): Game.fort_map = map
	else: Game.night_map = map
	Game.test_map = "res://maps/%s.tscn" % map
	w = World.new()
	add_child(w)
	w.no_perches = true
	w.setup(Game.mode)
	w.director.running = false
	w.director.set_process(false)
	for z: Zombie in w.zombies.duplicate(): z.release()
	w.player.set_physics_process(false)
	w.player.collision_layer = 0
	for i in 12: await get_tree().physics_frame
	for o: Node in w.find_children("*", "CharacterBody3D", true, false): (o as CharacterBody3D).collision_layer = 0
	space = w.get_world_3d().direct_space_state
	ray.collision_mask = 1 | Terrain.LAYER | Terrain.BARRIER
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = 1.6
	body.shape = cap
	body.collision_mask = ray.collision_mask
	var half := w.play_half
	var tops := {} # cell -> Array of heights a body can stand at
	var ground := {} # cell -> height an enemy walks at there
	var n := int(half / STEP)
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var at := Vector3(x * STEP, 0, z * STEP)
			var c := Vector2i(x, z)
			var land := w.terrain.height(at.x, at.z)
			if w.grid.is_free(w.grid.to_cell(at)) and w.terrain.is_walkable(at.x, at.z):
				ground[c] = w.ground_at(at)
			var y := land + 40.0
			while y > land - 1.0:
				ray.from = Vector3(at.x, y, at.z)
				ray.to = Vector3(at.x, land - 1.0, at.z)
				var hit := space.intersect_ray(ray)
				if hit.is_empty(): break
				var top: float = hit["position"].y
				if hit["normal"].y > 0.7 and top > land - 0.5 and not w.terrain.in_water(at.x, at.z):
					body.transform.origin = Vector3(at.x, top + 0.8 + 0.12, at.z)
					if space.intersect_shape(body, 1).is_empty():
						if not tops.has(c): tops[c] = []
						tops[c].append([top, hit["collider"], top - land])
				y = top - 0.3
	# Which of them can be struck: as the game itself asks it.
	w.no_perches = false
	var safe := {} # [x, z, i] -> height
	for c: Vector2i in tops:
		for i in (tops[c] as Array).size():
			var at := Vector3(c.x * STEP, float(tops[c][i][0]), c.y * STEP)
			if w.out_of_reach(at) and not w.may_perch(at): safe[Vector3i(c.x, c.y, i)] = at.y
	# Nothing of the game may lie on one: whoever goes there for it would slide off.
	for prop: Dictionary in w.get_property_list():
		var held: Variant = w.get(prop["name"]) if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE else null
		if held is Array:
			for k in (held as Array).size():
				var spot: Variant = held[k]
				if spot is Dictionary: spot = spot.get("at", spot.get("top", null))
				if not spot is Vector3: continue
				var c := Vector2i(roundi(spot.x / STEP), roundi(spot.z / STEP))
				for i in (tops.get(c, []) as Array).size():
					if safe.has(Vector3i(c.x, c.y, i)) and (absf(float(safe[Vector3i(c.x, c.y, i)]) - spot.y) < 1.2 or spot.y == 0.0 and i == 0):
						print("  ON ONE: %s[%d] at %s" % [prop["name"], k, spot.snappedf(0.1)])
						break
	# How each is got to: over ground and tops that can be stood on.
	var kind := {}
	for pass_: Array in [["J", JUMP, ACROSS], ["L", LEAP, LEAP_ACROSS]]:
		var open: Array = []
		var seen := {}
		for c: Vector2i in tops:
			for i in (tops[c] as Array).size():
				var key := Vector3i(c.x, c.y, i)
				if not safe.has(key) or kind.has(key):
					open.append(key)
					seen[key] = true
		var r := int(float(pass_[2]) / STEP)
		while not open.is_empty():
			var key: Vector3i = open.pop_back()
			var from: float = tops[Vector2i(key.x, key.y)][key.z][0]
			for dx in range(-r, r + 1, 1 if r < 8 else 2):
				for dz in range(-r, r + 1, 1 if r < 8 else 2):
					var g := Vector2i(key.x + dx, key.y + dz)
					if not tops.has(g) or Vector2(dx, dz).length() > r: continue
					for i in (tops[g] as Array).size():
						var to := Vector3i(g.x, g.y, i)
						if seen.has(to) or not safe.has(to) or kind.has(to): continue
						if float(tops[g][i][0]) - from <= float(pass_[1]):
							seen[to] = true
							kind[to] = pass_[0]
							open.append(to)
	# Grouped.
	var groups := []
	var done := {}
	for key: Vector3i in kind:
		if done.has(key): continue
		var group := [key]
		done[key] = true
		var k := 0
		while k < group.size():
			var a: Vector3i = group[k]
			k += 1
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					var g := Vector2i(a.x + dx, a.y + dz)
					for i in (tops.get(g, []) as Array).size():
						var b := Vector3i(g.x, g.y, i)
						if kind.has(b) and not done.has(b) and absf(float(safe[b]) - float(safe[a])) < 0.8:
							done[b] = true
							group.append(b)
		groups.append(group)
	groups.sort_custom(func(a, b): return a.size() > b.size())
	var lines := []
	var jumped := 0
	for g: Array in groups:
		var mid := Vector3.ZERO
		var j := false
		var low := INF
		var high := -INF
		var above := 0.0
		for key: Vector3i in g:
			mid += Vector3(key.x * STEP, safe[key], key.y * STEP)
			j = j or kind[key] == "J"
			low = minf(low, safe[key])
			high = maxf(high, safe[key])
			above = maxf(above, tops[Vector2i(key.x, key.y)][key.z][2])
		mid /= g.size()
		if j: jumped += 1
		var way := w.way_down(mid)
		lines.append("%s %6.1f m2 at %s from %.1f to %.1f, %.1f over the land, off it %s" % ["J" if j else "L", g.size() * STEP * STEP, mid.snappedf(0.1), low, high, above, "NOWHERE" if way == Vector3.ZERO else ""])
	print("PERCHES %s: %d places, %d of them by jumping" % [map, groups.size(), jumped])
	if OS.get_environment("LIST") != "":
		for l: String in lines: print("  ", l)
	if OS.get_environment("OUT") != "":
		var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
		var out := []
		for g: Array in groups:
			for key: Vector3i in g: out.append([key.x, key.y, snappedf(safe[key], 0.01), kind[key]])
		f.store_string(JSON.stringify(out))
	get_tree().quit()
