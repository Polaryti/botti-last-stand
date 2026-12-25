extends Node
## Walks a map the way a body can: from (X, Z), over every place a player can walk, jump or drop to, and then
## back. What can be got into and not out of is a trap. Each is then tried with the game's own player: it is
## printed ("REAL from ... to ...") only if that player cannot get out either (LL-102).
##   MAP=campanara X=-60 Z=0 godot --headless --path . --fixed-fps 60 res://tests/crawl.tscn
## STEP: metres between places (0.5). TOP: the most heaps to try. FILL=<file>: writes MapRoot.fills for the
## map, the points of its land to raise so that the proven trenches are gone (put them in maps/<map>.tscn,
## and run it again until none is left). About five minutes for a large map.
const RISE := 1.12 # a jump's height, near enough
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
var w: World
var space: PhysicsDirectSpaceState3D
var body: PhysicsShapeQueryParameters3D
var ray: PhysicsRayQueryParameters3D
var step := 0.5
var pos := PackedVector3Array()
var ids := {} # (ix, iz) -> PackedInt32Array of nodes there
var to_from: Array[PackedInt32Array] = [] # who can reach each node
var walkable := 0.70
var half := 0.0
var under := 0
var proven := []
func _ready() -> void: _run.call_deferred()
func ev(n: String, d := "") -> String:
	var v := OS.get_environment(n)
	return v if v != "" else d
func motion(from: Vector3, by: Vector3) -> float:
	body.transform.origin = from + Vector3.UP * (0.875 + 0.03)
	body.motion = by
	return space.cast_motion(body)[0]
func node_at(p: Vector3) -> int:
	var c := Vector2i(roundi(p.x / step), roundi(p.z / step))
	var here: PackedInt32Array = ids.get(c, PackedInt32Array())
	for i in here:
		if absf(pos[i].y - p.y) < 0.35: return i
	return -1
func add(p: Vector3) -> int:
	var c := Vector2i(roundi(p.x / step), roundi(p.z / step))
	var here: PackedInt32Array = ids.get(c, PackedInt32Array())
	var n := pos.size()
	pos.append(p); here.append(n); ids[c] = here; to_from.append(PackedInt32Array())
	return n
func normal(p: Vector3) -> Vector3:
	# the kindest ground under the feet
	var best := Vector3.ZERO
	for o: Vector3 in [Vector3.ZERO, Vector3(0.2, 0, 0), Vector3(-0.2, 0, 0), Vector3(0, 0, 0.2), Vector3(0, 0, -0.2)]:
		ray.from = p + o + Vector3.UP * 0.4; ray.to = p + o + Vector3.DOWN * 0.45
		var hit := space.intersect_ray(ray)
		if not hit.is_empty() and hit["normal"].y > best.y: best = hit["normal"]
	return best
## Down from here to a floor; and off it again where it is too steep to stand on.
func settle(p: Vector3) -> Vector3:
	var a := _settle(p)
	if a.y < -100.0 or (a.y < w.terrain.height(a.x, a.z) - 0.6 and p.y > w.terrain.height(p.x, p.z) - 0.6):
		# A cast that starts a hair inside the land goes through it. Again from a little higher; a body is pushed out.
		for lift: float in [0.12, 0.3, 0.6]:
			if motion(p + Vector3.UP * lift, Vector3.UP * 0.02) < 1.0: continue
			var b := _settle(p + Vector3.UP * lift)
			if b.y > a.y + 0.5: a = b
	return a
func _settle(p: Vector3) -> Vector3:
	for k in 24:
		var f := motion(p, Vector3.DOWN * 120.0)
		if f >= 1.0: return Vector3(p.x, -999, p.z)
		p.y -= 120.0 * f
		var n := normal(p)
		if n.y >= walkable or n == Vector3.ZERO: return p
		var off := Vector3(n.x, 0, n.z).normalized() * 0.4
		var g := motion(p + Vector3.UP * 0.05, off)
		if g < 0.2: return p # wedged
		p += off * g + Vector3.UP * 0.02
	return p
func _run() -> void:
	Game.night_map = ev("MAP", "campanara"); Game.fort_map = Game.night_map
	Game.quality = 0; Game.quality_auto = false
	step = float(ev("STEP", "0.5"))
	Game.conquest = Game.CONQUEST_MAPS.has(Game.night_map)
	if Game.conquest:
		Game.conquest_map = Game.night_map
	Game.mode = Game.Mode.FORT if Game.FORT_MAPS.has(Game.night_map) and not Game.MAPS.has(Game.night_map) else Game.Mode.NIGHT
	w = World.new(); add_child(w); w.setup(Game.mode)
	if w.times: # (Alhora: TIME 0 is the city now, 1 the city then)
		w.land.set_process(false)
		w.times.stand(int(OS.get_environment("TIME")))
	w.director.elapsed = 100.0
	print("pits filled ", w.terrain.fills.size())
	for i in 30: await get_tree().physics_frame
	var p := w.player
	if w.astra_war:
		w.astra_war.phase = AstraWar.Phase.WAR
		for i in w.astra_war.land.ring: w.astra_war.owned[i] = true
		if not w.light_bridges.is_empty(): w.astra_war._relight(true)
		for i in 3: await get_tree().physics_frame
	half = w.terrain.half_extent - 2.0
	space = w.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new(); cap.radius = 0.36; cap.height = 1.75
	body = PhysicsShapeQueryParameters3D.new(); body.shape = cap; body.collision_mask = 1 | Terrain.LAYER | Terrain.BARRIER; body.exclude = [p.get_rid()]; body.margin = 0.0
	ray = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, body.collision_mask, [p.get_rid()])
	walkable = cos(p.floor_max_angle) - 0.01
	var home := w.spawn_point_near(Vector3(float(ev("X", "0")), 0, float(ev("Z", "0"))), 0.0, 30.0)
	home.y = w.ground_at(Vector3(home.x, 200, home.z)) + 0.5
	home.x = roundf(home.x / step) * step; home.z = roundf(home.z / step) * step
	home = settle(home)
	print("home ", home, " floor angle ", rad_to_deg(p.floor_max_angle), " half ", half)
	var line := PackedInt32Array([add(home)])
	var at := 0
	var t0 := Time.get_ticks_msec()
	var water := w.isle_sea != null
	var holes := []
	while at < line.size():
		var i := line[at]; at += 1
		var here := pos[i]
		if at % 50000 == 0: print("  .. %d of %d, %d s" % [at, line.size(), (Time.get_ticks_msec() - t0) / 1000])
		if here.y < -100.0: continue
		var up := motion(here, Vector3.UP * RISE) * RISE
		for d in DIRS:
			var by := Vector3(d.x * step, 0, d.y * step)
			var goal := Vector3(roundf(here.x / step) * step, here.y, roundf(here.z / step) * step) + by
			by = Vector3(goal.x - here.x, 0, goal.z - here.z)
			if absf(goal.x) > half or absf(goal.z) > half: continue
			var done := -1
			for lift: float in [minf(0.3, up), up]:
				if done >= 0: break
				var f := motion(here + Vector3.UP * lift, by)
				if f < 0.999: continue
				var down := settle(here + Vector3.UP * lift + by)
				if water and w.isle_sea.too_deep(down): done = -2; break
				if w.land is RodamonWalk and down.y < RodamonWalk.FALLS: done = -2; break # (caught, and swung back)
				done = node_at(down)
				if done < 0:
					done = add(down); line.append(done)
				elif done == i: done = -1; continue
				var had := to_from[done]
				had.append(i); to_from[done] = had
	print("nodes %d in %d s" % [pos.size(), (Time.get_ticks_msec() - t0) / 1000])
	# Back from the start, against the arrows.
	var back := PackedByteArray(); back.resize(pos.size())
	back[0] = 1
	line = PackedInt32Array([0]); at = 0
	while at < line.size():
		var i := line[at]; at += 1
		for o in to_from[i]:
			if back[o] == 0: back[o] = 1; line.append(o)
	var lost := {}
	for i in pos.size():
		if back[i] == 0: lost[i] = true
	print("cannot get back from %d" % lost.size())
	# In heaps.
	var heaps := []
	var seen := {}
	for i: int in lost:
		if seen.has(i): continue
		var heap := [i]; seen[i] = true; var k := 0
		while k < heap.size():
			var q := pos[heap[k]]; k += 1
			var c := Vector2i(roundi(q.x / step), roundi(q.z / step))
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					for o in (ids.get(c + Vector2i(dx, dz), PackedInt32Array()) as PackedInt32Array):
						if lost.has(o) and not seen.has(o) and absf(pos[o].y - q.y) < 3.0: seen[o] = true; heap.append(o)
		heaps.append(heap)
	heaps.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	for h: Array in heaps.slice(0, int(ev("TOP", "80"))):
		var box := AABB(pos[h[0]], Vector3.ZERO)
		for i: int in h: box = box.expand(pos[i])
		var mid: Vector3 = pos[h[h.size() / 2]]
		var way := "?"
		for i: int in h:
			for o in to_from[i]:
				if not lost.has(o): way = str(pos[o].snapped(Vector3.ONE * 0.1)) + " -> " + str(pos[i].snapped(Vector3.ONE * 0.1)); break
			if way != "?": break
		var ground := w.terrain.height(mid.x, mid.z)
		var hit := ""
		ray.from = mid + Vector3.UP * 0.5; ray.to = mid + Vector3.DOWN * 0.6
		var r := space.intersect_ray(ray)
		if not r.is_empty(): hit = str((r["collider"] as Node).name)
		var real := await proof(h, lost, back)
		if real == "": continue
		print(real)
		proven.append(h)
		print("TRAP n %d at %s box %s y %.1f..%.1f land %.1f in from %s floor %s" % [h.size(), mid.snapped(Vector3.ONE * 0.1), box.size.snapped(Vector3.ONE * 0.1), box.position.y, box.end.y, ground, way, hit])
	print("heaps ", heaps.size())
	if ev("FILL") != "": fill(heaps, back)
	get_tree().quit()

## The same with the game's own body: in at the way found, then every way out for a while.
func proof(h: Array, lost: Dictionary, back: PackedByteArray) -> String:
	var p := w.player
	var ways := 0
	for i: int in h:
		for o in to_from[i]:
			if lost.has(o): continue
			ways += 1
			if ways > 6: return ""
			p.aboard = -1; p.dead = false; p.hp = 100.0; p.guard_left = 9999.0; p.canopy = false
			p.global_position = pos[o] + Vector3.UP * 0.05; p.velocity = Vector3.ZERO
			var by := pos[i] - pos[o]; by.y = 0
			p.yaw = atan2(-by.x, -by.z); p.rotation.y = p.yaw
			for t in 50:
				p.input_move = Vector2(0, -1) if t < 14 else Vector2.ZERO
				p.input_jump = t == 2
				await get_tree().physics_frame
			if loose(p, back): continue
			var into := p.global_position
			var out := false
			for k in 24:
				var a := TAU * (k * 5 % 24) / 24.0
				p.yaw = a; p.rotation.y = a
				for t in 40:
					p.input_move = Vector2(0, -1); p.input_jump = t % 12 == 0
					await get_tree().physics_frame
				if loose(p, back): out = true; break
				if p.global_position.y < -40.0: break
			p.input_move = Vector2.ZERO
			if not out:
				return "REAL from %s to %s, ends %s" % [pos[o].snapped(Vector3.ONE * 0.1), into.snapped(Vector3.ONE * 0.1), p.global_position.snapped(Vector3.ONE * 0.1)]
	return ""
func loose(p: Player, back: PackedByteArray) -> bool:
	var c := Vector2i(roundi(p.global_position.x / step), roundi(p.global_position.z / step))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for o in (ids.get(c + Vector2i(dx, dz), PackedInt32Array()) as PackedInt32Array):
				if back[o] == 1 and absf(pos[o].y - p.global_position.y) < 0.5: return true
	return false

func fill(heaps: Array, back: PackedByteArray) -> void:
	var t := w.terrain
	var c := Terrain.CELL
	var good := {} # vertices of the land somebody can stand at and leave
	for i in pos.size():
		if back[i] == 0: continue
		var v := Vector2i(roundi((pos[i].x + t.half_extent) / c), roundi((pos[i].z + t.half_extent) / c))
		if Vector2(pos[i].x + t.half_extent - v.x * c, pos[i].z + t.half_extent - v.y * c).length() < 0.8 and absf(pos[i].y - t.ground_height(pos[i].x, pos[i].z)) < 0.6: good[v] = true
	var out := PackedVector3Array(t.fills)
	for h: Array in proven:
		if h.any(func(i: int) -> bool: return pos[i].y > -100.0 and pos[i].y < Terrain.ISLE_SEA_Y - 1.0) and not t.isle.is_empty(): continue # the sea's own
		var bad := {}
		for i: int in h:
			var q := pos[i]
			if q.y > -100.0 and absf(q.y - t.ground_height(q.x, q.z)) > 3.5: continue
			var f := Vector2((q.x + t.half_extent) / c, (q.z + t.half_extent) / c)
			for v: Vector2i in [Vector2i(floori(f.x), floori(f.y)), Vector2i(ceili(f.x), floori(f.y)), Vector2i(floori(f.x), ceili(f.y)), Vector2i(ceili(f.x), ceili(f.y))]:
				if not good.has(v): bad[v] = true
		# One way out is enough: a slope no steeper than 32 degrees up to the edge that takes the least earth.
		var side := t.vertices_per_side
		var edges := {}
		for v: Vector2i in bad:
			for d in DIRS:
				if good.has(v + d) and not bad.has(v + d): edges[v + d] = true
		var least := INF
		var best := {}
		for e: Vector2i in edges:
			var high: float = t.visual[e.y * side + e.x]
			var far := {e: 0.0}
			var open := [e]
			while not open.is_empty():
				var k: Vector2i = open.pop_front()
				for d in DIRS:
					var o := k + d
					if not bad.has(o): continue
					var to: float = far[k] + c * Vector2(d).length()
					if to < float(far.get(o, INF)) - 0.01: far[o] = to; open.append(o)
			var sum := 0.0
			var raised := {}
			for v: Vector2i in bad:
				var need := high - 0.62 * float(far.get(v, INF)) - t.visual[v.y * side + v.x]
				if need > 0.05: sum += need; raised[v] = high - 0.62 * float(far[v])
			if far.size() > 1 and sum < least: least = sum; best = raised
		var n := best.size()
		for v: Vector2i in best: out.append(Vector3(v.x * c - t.half_extent, snappedf(best[v], 0.05), v.y * c - t.half_extent))
		print("FILLED heap of %d with %d points, %.0f m of earth, near %s" % [h.size(), n, least, (Vector2(best.keys()[0]) * c - Vector2.ONE * t.half_extent) if n > 0 else Vector2.ZERO])
	# One height to a point: the highest asked for.
	var one := {}
	for f in out: one[Vector2(f.x, f.z)] = maxf(f.y, one.get(Vector2(f.x, f.z), -INF))
	var words := PackedStringArray()
	for k: Vector2 in one: words.append("%s, %s, %s" % [String.num(k.x, 2), String.num(one[k], 2), String.num(k.y, 2)])
	var file := FileAccess.open(ev("FILL"), FileAccess.WRITE); file.store_string("fills = PackedVector3Array(" + ", ".join(words) + ")"); file.close()
	print("fills now ", one.size())
