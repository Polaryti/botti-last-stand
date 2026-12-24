class_name CampanaCity
## The Bell-Mountain's city (docs/CAMPANARA.md, DEC-030): the ramparts facing its tiers' walls, its
## townhouses, the steam bell-lifts, the old gods carved at the Great Face's foot, the Temple Beneath
## and the Bell Bridge. CampanaBuilder draws the towers, the Carillon and the camps.
## The city's stone is a warm golden limestone laid in courses; its roofs are copper gone green, slate,
## and brass; its windows are lit at night. The founders built over the old gods' mountain and bound
## what they found there in brass and bells.

const BRIDGE_HALF := 1.5
const ASHLAR := Color(0.74, 0.66, 0.53)
const ASHLAR_WARM := Color(0.8, 0.7, 0.53)
const ASHLAR_DARK := Color(0.55, 0.49, 0.41)
const RUSTIC := Color(0.5, 0.45, 0.39)
const COPING := Color(0.84, 0.78, 0.66)
const SLATE := Color(0.25, 0.27, 0.32)
const SLATE_DARK := Color(0.18, 0.19, 0.23)
const ROCK := Color(0.47, 0.43, 0.39)
const WINDOW_LIT := Color(1.0, 0.74, 0.4)
const WINDOW_LIT_COOL := Color(0.98, 0.84, 0.6)
## The houses' render colours, and their shutters'.
const RENDERS := [Color(0.82, 0.7, 0.5), Color(0.78, 0.58, 0.46), Color(0.86, 0.8, 0.66), Color(0.72, 0.52, 0.36), Color(0.8, 0.66, 0.58), Color(0.7, 0.64, 0.52)]
const SHUTTERS := [Color(0.2, 0.36, 0.32), Color(0.22, 0.28, 0.42), Color(0.46, 0.18, 0.14), Color(0.3, 0.3, 0.2)]
const STOREY := 3.1
const WALL_COURSE := 1.6
## The lift's cage: half its width, and how fast it climbs (metres a second); CampanaWar moves it.
const LIFT_HALF := 1.3
const LIFT_POST := 1.75


# --- The ramparts ------------------------------------------------------------------------------------

## Whether a steep face belongs to the city (faced in ashlar) or is the island's own rock: the tiers'
## walls are the city's, from the Lower Ring's up; the plain's banks and the Hermitage Crag are rock.
static func is_city(x: float, z: float, hi: float) -> bool:
	return hi > 8.0 and Vector2(x - 30.0, z - 128.0).length() > 24.0


## Every tier's wall faced with the founders' masonry: courses of golden ashlar laid in bond on one
## battered face, string courses, buttresses, a coped and crenellated parapet where the tier is level
## behind it (open where a road, the Bell Bridge or a lift's landing comes over the rim), lit
## casemate windows in the deeper walls, and now and then a bell on a bracket over the drop. Drawn in
## 40 m chunks, made once and kept (FontaFlora).
##
## Each wall is one unbroken shell. Its middle line is traced over the land (_wall_lines), smoothed and
## stepped every WALL_STEP; at each step the wall's foot and rim are found, and its face set out clear
## of the ground as drawn (Terrain.mesh_height). The courses are lofted between those shared steps, so
## there is no joint for the ground or the sky to show through. (It was once a slab to every 2.5 m of
## the land: they overlapped, leaned each its own way, and left slits; Mario, 21 Dec: "refine the hill
## walls".)
const BUTTRESS_APART := 12.0
const WALL_STEP := 1.3
const WALL_LEAST := 1.6 # a bank lower than this is left to the grass
static func ramparts(b: MapBuilder, radius: float) -> void:
	var t := b.terrain
	var keep := b.xf
	b.stand_at(Transform3D.IDENTITY)
	var chunks := {}
	var glows := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 9090
	var openings := _rim_openings(b)
	var gaps: Array = b._plant_rooms.filter(func(r: Dictionary) -> bool: return str(r.get("kind", "")) == "temple_face")
	var hard := {"walks": PackedVector3Array(), "faces": PackedVector3Array(), "shut": []}
	for line: PackedVector2Array in _wall_lines(t, radius):
		for run: Array in _wall_runs(t, line, gaps):
			_lay_wall(t, run, openings, chunks, glows, rng, hard)
	harden(b, hard)
	if FontaFlora._recording != null:
		FontaFlora._recording["hard"] = hard
	for key: Vector2i in chunks:
		var wall := b.add(chunks[key])
		# (No name: a named piece is left out of StaticBatch, and the walls stood without the baked light: LL-121.)
		FontaFlora.keep_mesh("cliffs", wall)
		var m: ArrayMesh = (glows[key] as LowPoly).commit()
		if m.get_surface_count() > 0:
			m.surface_set_material(0, MesenllaBuilder.glow_material())
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.w.add_child(mi)
			FontaFlora.keep_mesh("cliffs", mi)
	b.stand_at(keep)


## What is solid of the ramparts: the faces and parapets stop a body, the coping behind them carries one, and nobody
## plans a way through either. (The walls stand clear of the slope they face, up to 2.4 m, so for as long as only the
## slope was solid one walked into the masonry; and out through the parapet. Mario: "You can pass through the walls
## and ramparts". And a world made again from what was kept had not even the coping: LL-125.)
static func harden(b: MapBuilder, hard: Dictionary) -> void:
	if b.is_preview:
		return
	for part: Array in [["walks", "WallWalks", Terrain.LAYER], ["faces", "WallFaces", 1]]:
		var tris: PackedVector3Array = hard[part[0]]
		if tris.is_empty():
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(tris)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		var body := StaticBody3D.new()
		body.name = part[1]
		body.collision_layer = part[2]
		body.collision_mask = 0
		body.add_child(cs)
		b.w.add_child(body)
	for box: Array in hard["shut"]:
		b.w.grid_block_turned(box[0], box[1])


## A solid quad facing `out`: from behind it is not there, so nobody is ever shut in.
static func _hard4(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	if (c - a).cross(b - a).dot(out) > 0.0:
		faces.append_array([a, b, c, a, c, d])
	else:
		faces.append_array([a, c, b, a, d, c])


## The middle lines of the island's walls: where the land crosses halfway between the highest and the
## lowest ground near it, on ground too steep to walk (marching squares over the land's own vertices),
## joined end to end, smoothed, and stepped every WALL_STEP.
static func _wall_lines(t: Terrain, radius: float) -> Array[PackedVector2Array]:
	var c := Terrain.CELL
	var n := int(radius * 2.0 / c) + 1
	var h := PackedFloat32Array()
	h.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = t.ground_height(-radius + i * c, -radius + j * c)
	var m := PackedFloat32Array()
	m.resize(n * n)
	for j in range(2, n - 2):
		for i in range(2, n - 2):
			var hi := -INF
			var lo := INF
			for dj in range(-2, 3):
				for di in range(-2, 3):
					var v := h[(j + dj) * n + i + di]
					hi = maxf(hi, v)
					lo = minf(lo, v)
			m[j * n + i] = h[j * n + i] - (hi + lo) * 0.5 if hi - lo > WALL_LEAST else NAN
	var links := {} # an edge of the grid the line crosses: the edges it goes on to
	var where := {}
	for j in range(2, n - 3):
		for i in range(2, n - 3):
			var at: Array[int] = [j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i]
			if is_nan(m[at[0]] + m[at[1]] + m[at[2]] + m[at[3]]):
				continue
			var cut: Array[Vector2i] = []
			for e in 4:
				var p := at[e]
				var q := at[(e + 1) % 4]
				if (m[p] > 0.0) == (m[q] > 0.0) or absf(h[p] - h[q]) < 0.9:
					continue
				var key := Vector2i(mini(p, q), maxi(p, q))
				cut.append(key)
				if not where.has(key):
					var f := m[p] / (m[p] - m[q])
					var a := Vector2(-radius + (p % n) * c, -radius + (p / n) * c)
					var z := Vector2(-radius + (q % n) * c, -radius + (q / n) * c)
					where[key] = a.lerp(z, f)
			for k in range(0, cut.size() - 1, 2):
				for pair: Array in [[cut[k], cut[k + 1]], [cut[k + 1], cut[k]]]:
					if not links.has(pair[0]):
						links[pair[0]] = []
					(links[pair[0]] as Array).append(pair[1])
	var out: Array[PackedVector2Array] = []
	var used := {}
	# The open lines from their ends first, then the closed ones.
	for ends: bool in [true, false]:
		for start: Vector2i in links:
			if used.has(start) or (ends and (links[start] as Array).size() != 1):
				continue
			var pts := PackedVector2Array()
			var at := start
			while true:
				used[at] = true
				pts.append(where[at])
				var next := Vector2i(-1, -1)
				for q: Vector2i in links[at]:
					if not used.has(q):
						next = q
						break
				if next.x < 0:
					break
				at = next
			var closed := not ends and pts.size() > 8 and pts[0].distance_to(pts[-1]) < c * 2.5
			if closed:
				pts.append(pts[0])
			if pts.size() >= 3:
				out.append(_smooth_line(pts, closed))
	return out


static func _smooth_line(pts: PackedVector2Array, closed: bool) -> PackedVector2Array:
	for _pass in 2:
		pts = _restep(pts, WALL_STEP)
		for _i in 5:
			var was := pts.duplicate()
			var last := pts.size() - 1
			for k in range(1, last):
				pts[k] = was[k] * 0.5 + (was[k - 1] + was[k + 1]) * 0.25
			if closed and last > 2:
				pts[0] = was[0] * 0.5 + (was[1] + was[last - 1]) * 0.25
				pts[last] = pts[0]
	return pts


static func _restep(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var length := 0.0
	for k in pts.size() - 1:
		length += pts[k].distance_to(pts[k + 1])
	var parts := maxi(1, roundi(length / step))
	var each := length / parts
	var out := PackedVector2Array([pts[0]])
	var run := 0.0
	for k in pts.size() - 1:
		var seg := pts[k].distance_to(pts[k + 1])
		while out.size() < parts and seg > 0.0 and run + seg >= each * out.size():
			out.append(pts[k].lerp(pts[k + 1], (each * out.size() - run) / seg))
		run += seg
	out.append(pts[-1])
	return out


## A traced line made into stretches of wall: at each step {"p" on the ground plane, "out", "hi", "lo",
## "rim" and "foot" (how far out the face stands at either)}, broken where there is no wall to face
## (a bank too low, another map's cliff, the Temple Beneath's mouth).
static func _wall_runs(t: Terrain, line: PackedVector2Array, gaps: Array) -> Array:
	var runs := []
	var run := []
	var n := line.size()
	var closed := line[0].distance_to(line[-1]) < 0.01
	for k in n:
		var before := line[k - 1] if k > 0 else line[n - 2] if closed else line[0]
		var after := line[k + 1] if k < n - 1 else line[1] if closed else line[n - 1]
		var along := (after - before).normalized()
		var out := Vector2(along.y, -along.x)
		var p := line[k]
		if t.ground_height(p.x + out.x, p.y + out.y) > t.ground_height(p.x - out.x, p.y - out.y):
			out = -out
		# Up the slope to where it levels, and down.
		var ends := PackedFloat32Array()
		for way: float in [-1.0, 1.0]:
			var s := 0.0
			var was := t.ground_height(p.x, p.y)
			while s < 5.0:
				var now := t.ground_height(p.x + out.x * way * (s + 0.5), p.y + out.y * way * (s + 0.5))
				if (was - now) * way < 0.3:
					break
				was = now
				s += 0.5
			ends.append(was)
			ends.append(s * way)
		var hi := ends[0]
		var lo := maxf(ends[2], Terrain.ISLE_SEA_Y - 1.2)
		var ok := hi - lo > WALL_LEAST and is_city(p.x, p.y, hi)
		for g: Dictionary in gaps:
			var local: Vector3 = (g["inverse"] as Transform3D) * Vector3(p.x, 0, p.y)
			if absf(local.x) < (g["half"] as Vector2).x and absf(local.z) < (g["half"] as Vector2).y:
				ok = false
		if ok:
			run.append({"p": p, "out": out, "hi": hi, "lo": lo, "rim": ends[1], "foot": ends[3]})
		elif not run.is_empty():
			runs.append(run)
			run = []
	if not run.is_empty():
		runs.append(run)
	runs = runs.filter(func(r: Array) -> bool: return r.size() >= 3)
	for r: Array in runs:
		_set_out(t, r)
	return runs


## The face of a stretch set out: its rim, foot and heights evened along it (so it never jags), then
## pushed clear of the ground as it is drawn.
static func _set_out(t: Terrain, r: Array) -> void:
	var n := r.size()
	for key: String in ["rim", "foot", "hi", "lo"]:
		for _i in 3:
			var was := PackedFloat32Array()
			for s: Dictionary in r:
				was.append(s[key])
			for k in range(1, n - 1):
				# A level rim stays exactly level; only a slope or a step is evened.
				r[k][key] = was[k] * 0.5 + (was[k - 1] + was[k + 1]) * 0.25
	var need := PackedFloat32Array()
	need.resize(n)
	for k in n - 1:
		var a: Dictionary = r[k]
		var e: Dictionary = r[k + 1]
		var push := 0.0
		for f: float in [0.0, 0.33, 0.67, 1.0]:
			var out := ((a["out"] as Vector2).lerp(e["out"], f)).normalized()
			var p := (a["p"] as Vector2).lerp(e["p"], f)
			var hi := lerpf(a["hi"], e["hi"], f)
			var lo := lerpf(a["lo"], e["lo"], f)
			var rim := lerpf(a["rim"], e["rim"], f)
			var foot := lerpf(a["foot"], e["foot"], f)
			for i in 8:
				var g := i / 7.0
				var y := lerpf(lo + 0.35, hi - 0.1, g)
				var s := lerpf(foot, rim, g)
				while push < 2.4:
					var q := p + out * (s + push)
					if t.mesh_height(q.x, q.y) < y:
						break
					push += 0.12
		need[k] = maxf(need[k], push)
		need[k + 1] = maxf(need[k + 1], push)
	var even := need.duplicate()
	for _i in 4:
		var was := even.duplicate()
		for k in n:
			even[k] = maxf(need[k], (was[maxi(k - 1, 0)] + was[k] + was[mini(k + 1, n - 1)]) / 3.0)
	for k in n:
		r[k]["rim"] += even[k] + 0.12
		r[k]["foot"] += even[k] + 0.12


## A point of the face at a step: at height y, `proud` metres out of it.
static func _on_wall(s: Dictionary, y: float, proud := 0.0) -> Vector3:
	var g := (y - float(s["lo"])) / maxf(0.5, float(s["hi"]) - float(s["lo"]))
	var at: Vector2 = (s["p"] as Vector2) + (s["out"] as Vector2) * (lerpf(s["foot"], s["rim"], g) + proud)
	return Vector3(at.x, y, at.y)


static func _lay_wall(t: Terrain, r: Array, openings: Array, chunks: Dictionary, glows: Dictionary, rng: RandomNumberGenerator, hard: Dictionary) -> void:
	var walks: PackedVector3Array = hard["walks"]
	var faces: PackedVector3Array = hard["faces"]
	var n := r.size()
	var parapet := PackedByteArray()
	parapet.resize(n)
	for k in n:
		var s: Dictionary = r[k]
		var hi: float = s["hi"]
		var out: Vector2 = s["out"]
		var rim := _on_wall(s, hi)
		var back := absf(t.ground_height(rim.x - out.x * 3.5, rim.z - out.y * 3.5) - hi) < 0.5
		parapet[k] = 1 if back and hi - float(s["lo"]) > 3.0 and not _in_opening(openings, rim, t) else 0
	var last_buttress := -INF
	var run := 0.0
	for k in n - 1:
		var a: Dictionary = r[k]
		var e: Dictionary = r[k + 1]
		var mid: Vector2 = ((a["p"] as Vector2) + (e["p"] as Vector2)) * 0.5
		run += (a["p"] as Vector2).distance_to(e["p"])
		var key := Vector2i(int(floor(mid.x / 40.0)), int(floor(mid.y / 40.0)))
		if not chunks.has(key):
			chunks[key] = LowPoly.built()
			chunks[key].reads = {Grain.STONE: Grain.BLOCKS, Grain.PLASTER: Grain.BLOCKS, Grain.WOOD: Grain.BLOCKS}
			glows[key] = LowPoly.new()
		var l: LowPoly = chunks[key]
		var g: LowPoly = glows[key]
		var out2: Vector2 = ((a["out"] as Vector2) + (e["out"] as Vector2)).normalized()
		var out := Vector3(out2.x, 0, out2.y)
		var hi_a: float = a["hi"]
		var hi_e: float = e["hi"]
		var lo_a: float = a["lo"]
		var lo_e: float = e["lo"]
		var tall := (hi_a + hi_e - lo_a - lo_e) * 0.5
		var inside := Vector3(mid.x, (hi_a + lo_a) * 0.5, mid.y) - out * 40.0
		var up := func(y: float) -> Vector3: return Vector3(mid.x, y - 40.0, mid.y)
		# What a body meets: the face, and the land it hides closed to whoever plans a way.
		_hard4(faces, _on_wall(a, lo_a - 0.6), _on_wall(a, hi_a + 0.05), _on_wall(e, hi_e + 0.05), _on_wall(e, lo_e - 0.6), out)
		var stands := (float(a["foot"]) + float(e["foot"])) * 0.5
		var facing_out := Basis(Vector3.UP, atan2(out.x, out.z))
		var wide := (a["p"] as Vector2).distance_to(e["p"]) + 0.2
		if stands > 0.3:
			(hard["shut"] as Array).append([Transform3D(facing_out, Vector3(mid.x, lo_a, mid.y) + out * stands * 0.5), Vector3(wide, 4.0, stands)])
		# The courses.
		for c in range(floori((minf(lo_a, lo_e) - 0.6) / WALL_COURSE), ceili(maxf(hi_a, hi_e) / WALL_COURSE)):
			var y0a := maxf(c * WALL_COURSE, lo_a - 0.6)
			var y0e := maxf(c * WALL_COURSE, lo_e - 0.6)
			var y1a := maxf(y0a, minf((c + 1) * WALL_COURSE, hi_a + 0.05))
			var y1e := maxf(y0e, minf((c + 1) * WALL_COURSE, hi_e + 0.05))
			if y1a - y0a < 0.01 and y1e - y0e < 0.01:
				continue
			var band := posmod(c, 5) == 0 and (c + 1) * WALL_COURSE < minf(hi_a, hi_e) - 0.5 and c * WALL_COURSE > maxf(lo_a, lo_e)
			# Blocks two steps long, each course half a block on from the one below.
			var block := (k + posmod(c, 2)) / 2
			var shade := absi(hash(Vector2i(block, c))) % 1000 / 1000.0
			var col := ASHLAR_DARK if band else ASHLAR.lerp(ASHLAR_WARM, 0.8) if shade > 0.7 else ASHLAR
			col = col.darkened(0.15 * fposmod(shade * 7.0, 1.0) + 0.14 * clampf((maxf(hi_a, hi_e) - c * WALL_COURSE) / 16.0, 0.0, 1.0))
			var proud := 0.14 if band else 0.0
			var p0 := _on_wall(a, y0a, proud)
			var p1 := _on_wall(a, y1a, proud)
			var p2 := _on_wall(e, y1e, proud)
			var p3 := _on_wall(e, y0e, proud)
			# Each block a shade darker at its bed: the courses read without a line drawn between them.
			var bed := col.darkened(0.2)
			l._tri_shaded(p0, p1, p2, inside, bed, col, col)
			l._tri_shaded(p0, p2, p3, inside, bed, col, bed)
			if band:
				_face4(l, p1, p2, _on_wall(e, y1e), _on_wall(a, y1a), up.call(y1a), col.lightened(0.08))
				_face4(l, p0, p3, _on_wall(e, y0e), _on_wall(a, y0a), up.call(y0a + 80.0), bed)
		# The rim's coping, back over the ground's edge.
		var ta := _on_wall(a, hi_a + 0.05)
		var te := _on_wall(e, hi_e + 0.05)
		# As far back as it takes to reach ground as high: a wall set out clear of a slope left a slit behind its rim
		# that a body slid into (LL-102).
		var ba := _wall_back(t, ta, a["out"])
		var be := _wall_back(t, te, e["out"])
		_face4(l, ta, te, be, ba, up.call(minf(hi_a, hi_e)), COPING.darkened(0.12))
		if ta.distance_to(ba) + te.distance_to(be) > 3.6:
			walks.append_array([ta, te, be, ta, be, ba])
		# A stretch's own ends return into the hill.
		for end: Array in [[k == 0, a, e], [k == n - 2, e, a]]:
			if end[0]:
				var s: Dictionary = end[1]
				var o := Vector3((s["out"] as Vector2).x, 0, (s["out"] as Vector2).y)
				var f0 := _on_wall(s, float(s["lo"]) - 0.6)
				var f1 := _on_wall(s, float(s["hi"]) + 0.05)
				var beside := _on_wall(end[2], (f0.y + f1.y) * 0.5)
				_face4(l, f0, f1, f1 - o * 2.6, f0 - o * 2.6, beside - o, ASHLAR.darkened(0.12))
		if parapet[k] == 1 and parapet[k + 1] == 1:
			_parapet(l, a, e, k, k == 0 or parapet[k - 1] == 0, k == n - 2 or parapet[k + 2] == 0)
			_hard_parapet(faces, a, e, 1.65 if k % 4 < 2 else 1.02, out)
			var over := (float(a["rim"]) + float(e["rim"])) * 0.5 - 0.36
			(hard["shut"] as Array).append([Transform3D(facing_out, Vector3(mid.x, hi_a, mid.y) + out * over), Vector3(wide, 4.0, 0.2)])
			var top := (_on_wall(a, hi_a) + _on_wall(e, hi_e)) * 0.5 - out * 0.35
			var luck := rng.randf()
			var turn := Basis(Vector3.UP, atan2(out.x, out.z))
			if luck < 0.008: # a bell on an iron bracket out over the drop
				var arm := top + out * 0.95 + Vector3(0, 1.7, 0)
				l.prism(top + Vector3(0, 0.9, 0), top + Vector3(0, 1.8, 0), 0.06, 0.06, 4, CampanaBuilder.IRON)
				l.prism(top + Vector3(0, 1.8, 0), arm + Vector3(0, 0.1, 0), 0.05, 0.04, 4, CampanaBuilder.IRON)
				CampanaBuilder.bell(l, arm, 0.55, CampanaBuilder.BRONZE)
			elif luck < 0.03 and k % 4 >= 2: # a lamp on the parapet, lit
				l.turned_box(top + Vector3(0, 1.3, 0), Vector3(0.12, 0.6, 0.12), CampanaBuilder.IRON, turn)
				g.turned_box(top + Vector3(0, 1.72, 0), Vector3(0.28, 0.32, 0.28), CampanaBuilder.LAMP, turn)
		var level := absf(lo_a - lo_e) < 0.25 and absf(hi_a - hi_e) < 0.25
		var at_foot := _on_wall(a, lo_a)
		if tall > 6.0 and level and k > 1 and k < n - 3 and run - last_buttress > BUTTRESS_APART and not t.near_cut_road(Vector2(at_foot.x, at_foot.z) + out2 * 1.5, 2.0):
			last_buttress = run
			_buttress(l, a, e, inside)
			var low := minf(lo_a, lo_e) - 0.6
			var high := minf(hi_a, hi_e) - 1.3
			var b0 := _on_wall(a, low, 1.5)
			var b1 := _on_wall(a, high, 0.75)
			var d0 := _on_wall(e, low, 1.5)
			var d1 := _on_wall(e, high, 0.75)
			_hard4(faces, b0, b1, d1, d0, out)
			_hard4(faces, b0, b1, _on_wall(a, high), _on_wall(a, low), b0 - d0)
			_hard4(faces, d0, d1, _on_wall(e, high), _on_wall(e, low), d0 - b0)
			_hard4(faces, b1, d1, _on_wall(e, high), _on_wall(a, high), Vector3.UP)
		elif tall > 7.0 and level and run - last_buttress > 3.0 and rng.randf() < 0.05: # a casemate's window, lit
			var wy := lo_a + tall * rng.randf_range(0.35, 0.7)
			var w0 := _on_wall(a, wy)
			var w1 := _on_wall(e, wy)
			var batter := atan((float(a["foot"]) - float(a["rim"])) / tall)
			var across := w1 - w0
			var facing := Vector3(across.z, 0, -across.x).normalized()
			if facing.dot(out) < 0.0:
				facing = -facing
			var lean := Basis(Vector3.UP, atan2(facing.x, facing.z)) * Basis(Vector3.RIGHT, -batter)
			var at := (w0 + w1) * 0.5
			l.turned_box(at, Vector3(1.0, 1.6, 0.24), ASHLAR_DARK.darkened(0.2), lean)
			g.turned_box(at + facing * 0.1, Vector3(0.6, 1.1, 0.12), WINDOW_LIT if rng.randf() < 0.7 else WINDOW_LIT_COOL, lean)


## Where a wall's coping meets the ground behind it.
static func _wall_back(t: Terrain, rim: Vector3, out: Vector2) -> Vector3:
	var s := 1.5
	while s < 5.0 and t.mesh_height(rim.x - out.x * s, rim.z - out.y * s) < rim.y - 0.2:
		s += 0.25
	return Vector3(rim.x - out.x * s, rim.y - 0.12, rim.z - out.y * s)


## Four points, two triangles, facing away from `within`.
static func _face4(l: LowPoly, a: Vector3, b: Vector3, c: Vector3, d: Vector3, within: Vector3, col: Color) -> void:
	l._tri(a, b, c, within, col)
	l._tri(a, c, d, within, col)


## One step of the parapet: a wall along the rim, its coping, and on every other pair of steps a merlon.
static func _parapet(l: LowPoly, a: Dictionary, e: Dictionary, k: int, first: bool, last: bool) -> void:
	_kerb(l, a, e, 0.0, 0.9, -0.62, -0.1, first, last, ASHLAR.darkened(0.03))
	_kerb(l, a, e, 0.9, 1.02, -0.68, -0.04, first, last, COPING)
	if k % 4 < 2:
		_kerb(l, a, e, 1.02, 1.65, -0.62, -0.1, first or k % 4 == 0, last or k % 4 == 1, ASHLAR_WARM.darkened(0.04))


## Its parapet, solid from both sides and on top, `tall` over the rim.
static func _hard_parapet(faces: PackedVector3Array, a: Dictionary, e: Dictionary, tall: float, out: Vector3) -> void:
	var p: Array[Vector3] = [] # front foot, front top, back foot, back top, of either end
	for s: Dictionary in [a, e]:
		var rim := _on_wall(s, float(s["hi"]))
		var o := Vector3((s["out"] as Vector2).x, 0, (s["out"] as Vector2).y)
		for along: float in [-0.04, -0.68]:
			p.append(rim + o * along + Vector3.DOWN * 0.1)
			p.append(rim + o * along + Vector3.UP * tall)
	_hard4(faces, p[0], p[1], p[5], p[4], out)
	_hard4(faces, p[2], p[3], p[7], p[6], -out)
	_hard4(faces, p[1], p[3], p[7], p[5], Vector3.UP)
	_hard4(faces, p[0], p[1], p[3], p[2], p[0] - p[4])
	_hard4(faces, p[4], p[5], p[7], p[6], p[4] - p[0])


## A length of kerb between two steps of a wall, from y0 to y1 over its rim and from `back` to `front`
## out of its face.
static func _kerb(l: LowPoly, a: Dictionary, e: Dictionary, y0: float, y1: float, back: float, front: float, cap_a: bool, cap_e: bool, col: Color) -> void:
	var p: Array[Vector3] = []
	for s: Dictionary in [a, e]:
		var hi: float = s["hi"]
		var rim := _on_wall(s, hi)
		var o := Vector3((s["out"] as Vector2).x, 0, (s["out"] as Vector2).y)
		for along: float in [front, back]:
			for y: float in [y0, y1]:
				p.append(rim + o * along + Vector3(0, y, 0))
	var centre := Vector3.ZERO
	for v in p:
		centre += v / 8.0
	_face4(l, p[0], p[1], p[5], p[4], centre, col)
	_face4(l, p[2], p[3], p[7], p[6], centre, col)
	_face4(l, p[1], p[3], p[7], p[5], centre, col.lightened(0.05))
	if cap_a:
		_face4(l, p[0], p[1], p[3], p[2], centre, col)
	if cap_e:
		_face4(l, p[4], p[5], p[7], p[6], centre, col)


## A buttress against one step of the wall: broad at the foot, dying into the face below the rim.
static func _buttress(l: LowPoly, a: Dictionary, e: Dictionary, inside: Vector3) -> void:
	var lo := minf(a["lo"], e["lo"]) - 0.6
	var top := minf(a["hi"], e["hi"]) - 1.3
	var col := ASHLAR_DARK.lightened(0.06)
	var a0 := _on_wall(a, lo, 1.5)
	var a1 := _on_wall(a, top - 0.9, 0.75)
	var e0 := _on_wall(e, lo, 1.5)
	var e1 := _on_wall(e, top - 0.9, 0.75)
	var wa0 := _on_wall(a, lo, -0.1)
	var wa1 := _on_wall(a, top, -0.02)
	var we0 := _on_wall(e, lo, -0.1)
	var we1 := _on_wall(e, top, -0.02)
	var core := (a0 + a1 + e0 + e1 + wa0 + wa1 + we0 + we1) / 8.0
	l._tri_shaded(a0, a1, e1, inside, col.darkened(0.2), col, col)
	l._tri_shaded(a0, e1, e0, inside, col.darkened(0.2), col, col.darkened(0.2))
	_face4(l, a0, a1, wa1, wa0, core, col.darkened(0.08))
	_face4(l, e0, e1, we1, we0, core, col.darkened(0.08))
	_face4(l, a1, e1, we1, wa1, core, COPING)


## Where something comes over a tier's rim, so its parapet stays open: the roads' cuts, the Bell
## Bridge's ends, the lifts' landings. Segments [a, b, reach] on the ground plane.
static func _rim_openings(b: MapBuilder) -> Array:
	var out := []
	for d: Dictionary in b.terrain.bridges():
		var a: Vector2 = d["a"]
		var e: Vector2 = d["b"]
		var along := (e - a).normalized()
		out.append([a - along * 3.0, a + along * 2.0, float(d["half"]) + 1.5])
		out.append([e - along * 2.0, e + along * 3.0, float(d["half"]) + 1.5])
	for lift: Dictionary in b.w.campana_lifts:
		var foot: Vector3 = lift["foot"]
		var fwd: Vector3 = (lift["basis"] as Basis).z
		out.append([Vector2(foot.x, foot.z), Vector2(foot.x + fwd.x * 14.0, foot.z + fwd.z * 14.0), 2.2])
	return out


static func _in_opening(openings: Array, at: Vector3, t: Terrain) -> bool:
	var p := Vector2(at.x, at.z)
	if t.near_cut_road(p, 1.2):
		return true
	for o: Array in openings:
		if Geometry2D.get_closest_point_to_segment(p, o[0], o[1]).distance_to(p) < float(o[2]):
			return true
	return false


# --- The townhouses ------------------------------------------------------------------------------------

## A house of the mountain city, `width` along X and `depth` along Z, `storeys` high, its door at the
## front (+Z): a rusticated stone ground floor with an arched door and a lit shop window, rendered
## floors over it in the island's warm colours with shuttered windows (some lit), string courses, a
## balcony, a cornice, and one of four roofs: 0 a copper mansard with dormers, 1 a slate gable with a
## bell-cote, 2 a copper dome on a drum, 3 a roof terrace with a copper cistern and a bell on a post.
## Copper pipes run down its walls.
static func townhouse(b: MapBuilder, width: float, depth: float, storeys: int, variant: int) -> void:
	var rng := b.seeded()
	var l := b.cell()
	var glow := LowPoly.new()
	glow.base = b.xf
	var hw := width * 0.5
	var hd := depth * 0.5
	var h := storeys * STOREY
	var render: Color = RENDERS[rng.randi() % RENDERS.size()]
	var shutter: Color = SHUTTERS[rng.randi() % SHUTTERS.size()]
	# The body: stone below, render above, a plinth.
	l.box(Vector3(0, 0.3, 0), Vector3(width + 0.3, 0.9, depth + 0.3), RUSTIC)
	l.box(Vector3(0, STOREY * 0.5 + 0.2, 0), Vector3(width, STOREY - 0.4, depth), ASHLAR_DARK.lerp(render, 0.15))
	l.box(Vector3(0, STOREY + (h - STOREY) * 0.5, 0), Vector3(width - 0.04, h - STOREY, depth - 0.04), render)
	# Pilaster strips up the front corners of the rendered floors.
	for cx: float in [-1.0, 1.0]:
		l.box(Vector3(cx * (hw - 0.25), STOREY + (h - STOREY) * 0.5, hd + 0.02), Vector3(0.5, h - STOREY, 0.06), COPING)
	# String courses at each floor, and the cornice.
	for s in range(1, storeys):
		l.box(Vector3(0, s * STOREY, 0), Vector3(width + 0.16, 0.18, depth + 0.16), COPING)
	l.box(Vector3(0, h + 0.12, 0), Vector3(width + 0.5, 0.3, depth + 0.5), COPING.darkened(0.05))
	# Windows: the front's shuttered, the back's plain.
	var bays := maxi(1, int(width / 2.3))
	var door_bay := bays / 2
	for s in storeys:
		var y := s * STOREY + 1.6
		for i in bays:
			var wx := -hw + (i + 0.5) * width / bays
			if s == 0:
				if i == door_bay:
					# The door under its arch, a lamp beside it.
					l.box(Vector3(wx, 1.25, hd + 0.03), Vector3(1.2, 2.2, 0.06), CampanaBuilder.DOOR)
					CampanaBuilder.arch(l, wx, 0.15, 2.35, hd + 0.04, 1.35, 0.06, COPING)
					l.box(Vector3(wx + 0.95, 2.4, hd + 0.2), Vector3(0.06, 0.06, 0.36), CampanaBuilder.IRON)
					glow.box(Vector3(wx + 0.95, 2.25, hd + 0.36), Vector3(0.2, 0.26, 0.2), CampanaBuilder.LAMP)
				else:
					var shop := rng.randf() < 0.5
					(glow if shop else l).box(Vector3(wx, 1.45, hd + 0.03), Vector3(1.3, 1.5, 0.06), WINDOW_LIT if shop else CampanaBuilder.WINDOW_DARK)
					l.box(Vector3(wx, 0.65, hd + 0.08), Vector3(1.5, 0.12, 0.2), COPING)
				continue
			_window(l, glow, Vector3(wx, y, hd + 0.03), rng, shutter, true)
			if (i + s) % 2 == 0:
				_window(l, glow, Vector3(wx, y, -hd - 0.03), rng, shutter, false, PI)
	# A balcony on the first floor, with a wrought-iron rail.
	if storeys >= 2 and rng.randf() < 0.55:
		var bx := -hw + (door_bay + 0.5) * width / bays
		var by := STOREY + 0.1
		l.box(Vector3(bx, by, hd + 0.45), Vector3(1.8, 0.12, 0.9), COPING)
		l.box(Vector3(bx, by + 0.95, hd + 0.86), Vector3(1.8, 0.05, 0.05), CampanaBuilder.IRON)
		for k in 7:
			l.box(Vector3(bx - 0.85 + k * 0.283, by + 0.5, hd + 0.86), Vector3(0.03, 0.9, 0.03), CampanaBuilder.IRON)
	# A copper downpipe at a front corner, and the steam pipe up a side to the roof.
	var px := (hw - 0.15) * (1.0 if rng.randf() < 0.5 else -1.0)
	CampanaBuilder.pipe(l, Vector3(px, 0.3, hd + 0.12), Vector3(px, h + 0.1, hd + 0.12), 0.07)
	if rng.randf() < 0.5:
		CampanaBuilder.pipe(l, Vector3(-px, 1.0, -hd + 0.6), Vector3(-px * 1.03, h + 1.6, -hd + 0.6), 0.1)
		l.prism(Vector3(-px * 1.03, h + 1.6, -hd + 0.6), Vector3(-px * 1.03, h + 2.0, -hd + 0.6), 0.16, 0.08, 6, CampanaBuilder.BRASS)
	_roof(l, glow, b, rng, width, depth, h + 0.27, variant)
	b.solid(Vector3(0, h * 0.5, 0), Vector3(width, h, depth))
	b.shine(glow)
	if not b.is_preview and rng.randf() < 0.3:
		b.w.add_glow(b.xf * Vector3(-hw + (door_bay + 0.5) * width / bays + 0.95, 2.3, hd + 0.6), Color(1.0, 0.72, 0.4), 1.2, 50.0)


## A window in a wall at `at` (its middle), facing +Z turned by `turn`: its recess dark or lit, a stone
## sill and lintel, and shutters folded back on the front.
static func _window(l: LowPoly, glow: LowPoly, at: Vector3, rng: RandomNumberGenerator, shutter: Color, shutters: bool, turn := 0.0) -> void:
	var basis := Basis(Vector3.UP, turn)
	var lit := rng.randf() < 0.38
	(glow if lit else l).turned_box(at, Vector3(0.82, 1.45, 0.06), (WINDOW_LIT if rng.randf() < 0.7 else WINDOW_LIT_COOL) if lit else CampanaBuilder.WINDOW_DARK, basis)
	l.turned_box(at + basis * Vector3(0, -0.8, 0.06), Vector3(1.05, 0.12, 0.18), COPING, basis)
	if shutters:
		# The shutters folded back, as one board behind the window (its two leaves show either side).
		l.turned_box(at + basis * Vector3(0, 0, -0.005), Vector3(1.82, 1.45, 0.05), shutter, basis)


static func _quad(l: LowPoly, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	l.gable(a, b, c, col)
	l.gable(a, c, d, col)


static func _roof(l: LowPoly, glow: LowPoly, _b: MapBuilder, rng: RandomNumberGenerator, width: float, depth: float, y: float, variant: int) -> void:
	var hw := width * 0.5 + 0.15
	var hd := depth * 0.5 + 0.15
	match variant % 4:
		0:
			# A mansard of copper gone green: steep lower slopes, a low top, two dormers at the front.
			var rise := 2.3
			var inset := 0.75
			var lo := [Vector3(-hw, y, hd), Vector3(hw, y, hd), Vector3(hw, y, -hd), Vector3(-hw, y, -hd)]
			var hi := [Vector3(-hw + inset, y + rise, hd - inset), Vector3(hw - inset, y + rise, hd - inset), Vector3(hw - inset, y + rise, -hd + inset), Vector3(-hw + inset, y + rise, -hd + inset)]
			for i in 4:
				_quad(l, lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i], CampanaBuilder.VERDIGRIS.darkened(0.04 * (i % 2)))
			var peak := Vector3(0, y + rise + 0.7, 0)
			for i in 4:
				l.gable(hi[i], hi[(i + 1) % 4], peak, CampanaBuilder.VERDIGRIS.darkened(0.12 + 0.04 * (i % 2)))
			for dx: float in [-width * 0.22, width * 0.22]:
				var at := Vector3(dx, y + 1.0, hd - inset * 0.55)
				l.box(at, Vector3(0.9, 1.3, 0.9), CampanaBuilder.VERDIGRIS.lightened(0.05))
				(glow if rng.randf() < 0.45 else l).box(at + Vector3(0, -0.05, 0.46), Vector3(0.5, 0.75, 0.04), WINDOW_LIT if rng.randf() < 0.45 else CampanaBuilder.WINDOW_DARK)
				l.gable(at + Vector3(-0.5, 0.65, 0.5), at + Vector3(0.5, 0.65, 0.5), at + Vector3(0, 1.1, 0.5), CampanaBuilder.VERDIGRIS.darkened(0.1))
			l.prism(peak, peak + Vector3(0, 1.0, 0), 0.06, 0.02, 4, CampanaBuilder.BRASS)
		1:
			# A slate gable along X, its end walls rendered, a bell-cote on one end.
			var rise := depth * 0.42
			var ridge := y + rise
			_quad(l, Vector3(-hw, y, hd), Vector3(hw, y, hd), Vector3(hw, ridge, 0), Vector3(-hw, ridge, 0), SLATE)
			_quad(l, Vector3(hw, y, -hd), Vector3(-hw, y, -hd), Vector3(-hw, ridge, 0), Vector3(hw, ridge, 0), SLATE_DARK)
			for sx: float in [-1.0, 1.0]:
				l.gable(Vector3(sx * (hw - 0.15), y, -hd + 0.15), Vector3(sx * (hw - 0.15), y, hd - 0.15), Vector3(sx * (hw - 0.15), ridge - 0.1, 0), COPING.darkened(0.1))
			l.prism(Vector3(-hw, ridge + 0.05, 0), Vector3(hw, ridge + 0.05, 0), 0.1, 0.1, 4, SLATE_DARK.darkened(0.2))
			var cote := Vector3(hw - 0.5, ridge, 0)
			l.box(cote + Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.9), COPING)
			l.box(cote + Vector3(0, 0.75, 0), Vector3(0.95, 0.75, 0.6), CampanaBuilder.WINDOW_DARK)
			l.gable(cote + Vector3(-0.55, 1.2, 0.5), cote + Vector3(0.55, 1.2, 0.5), cote + Vector3(0, 1.8, 0), SLATE)
			l.gable(cote + Vector3(0.55, 1.2, -0.5), cote + Vector3(-0.55, 1.2, -0.5), cote + Vector3(0, 1.8, 0), SLATE_DARK)
			CampanaBuilder.bell(l, cote + Vector3(0, 1.1, 0), 0.4, CampanaBuilder.BRONZE)
			# A chimney stack.
			l.box(Vector3(-hw + 1.0, ridge - 0.2, -hd * 0.4), Vector3(0.7, 2.0, 0.7), ASHLAR_DARK)
		2:
			# A copper dome on a drum, a lantern on top.
			var r := minf(hw, hd) * 0.82
			l.box(Vector3(0, y + 0.15, 0), Vector3(width + 0.3, 0.3, depth + 0.3), COPING)
			l.prism(Vector3(0, y + 0.3, 0), Vector3(0, y + 1.2, 0), r, r, 10, render_of(rng))
			for k in 10:
				var a := TAU * (k + 0.5) / 10.0
				(glow if k % 3 == 0 else l).box(Vector3(cos(a) * r * 0.99, y + 0.75, sin(a) * r * 0.99), Vector3(0.3, 0.5, 0.3), WINDOW_LIT if k % 3 == 0 else CampanaBuilder.WINDOW_DARK)
			var rows := [[0.0, 1.0], [0.3, 0.95], [0.55, 0.82], [0.75, 0.62], [0.9, 0.36], [1.0, 0.08]]
			for i in rows.size() - 1:
				var y0: float = y + 1.2 + float(rows[i][0]) * r * 0.95
				var y1: float = y + 1.2 + float(rows[i + 1][0]) * r * 0.95
				l.prism(Vector3(0, y0, 0), Vector3(0, y1, 0), r * float(rows[i][1]), r * float(rows[i + 1][1]), 10, CampanaBuilder.VERDIGRIS.darkened(0.03 * i))
			var top := y + 1.2 + r * 0.95
			l.prism(Vector3(0, top, 0), Vector3(0, top + 0.6, 0), 0.25, 0.25, 6, CampanaBuilder.BRASS_DARK)
			glow.prism(Vector3(0, top + 0.1, 0), Vector3(0, top + 0.5, 0), 0.2, 0.2, 6, CampanaBuilder.LAMP)
			l.prism(Vector3(0, top + 0.6, 0), Vector3(0, top + 1.4, 0), 0.3, 0.02, 6, CampanaBuilder.BRASS)
		_:
			# A roof terrace behind a parapet: a copper cistern on legs, a chimney pot, a bell on a post.
			l.box(Vector3(0, y + 0.05, 0), Vector3(width, 0.1, depth), ASHLAR_DARK)
			for sx: float in [-1.0, 1.0]:
				l.box(Vector3(sx * (hw - 0.1), y + 0.45, 0), Vector3(0.2, 0.8, depth + 0.3), COPING)
			for sz: float in [-1.0, 1.0]:
				l.box(Vector3(0, y + 0.45, sz * (hd - 0.1)), Vector3(width + 0.3, 0.8, 0.2), COPING)
			var c := Vector3(-hw * 0.4, y, -hd * 0.3)
			for k in 4:
				var a := TAU * (k + 0.5) / 4.0
				l.prism(c + Vector3(cos(a) * 0.6, 0, sin(a) * 0.6), c + Vector3(cos(a) * 0.6, 1.4, sin(a) * 0.6), 0.05, 0.05, 4, CampanaBuilder.IRON)
			l.prism(c + Vector3(0, 1.4, 0), c + Vector3(0, 2.8, 0), 0.85, 0.85, 10, CampanaBuilder.COPPER)
			l.prism(c + Vector3(0, 2.8, 0), c + Vector3(0, 3.2, 0), 0.85, 0.2, 10, CampanaBuilder.COPPER.darkened(0.15))
			CampanaBuilder.pipe(l, c + Vector3(0.6, 1.6, 0), Vector3(hw - 0.3, y - 0.5, -hd * 0.3), 0.06)
			l.box(Vector3(hw * 0.5, y + 0.9, hd * 0.3), Vector3(0.6, 1.8, 0.6), ASHLAR_DARK)
			l.prism(Vector3(hw * 0.5, y + 1.8, hd * 0.3), Vector3(hw * 0.5, y + 2.2, hd * 0.3), 0.18, 0.14, 6, CampanaBuilder.BRICK)
			var post := Vector3(hw * 0.4, y, -hd * 0.45)
			l.prism(post, post + Vector3(0, 2.2, 0), 0.05, 0.04, 4, CampanaBuilder.IRON)
			l.box(post + Vector3(0, 2.2, 0), Vector3(0.7, 0.06, 0.06), CampanaBuilder.IRON)
			CampanaBuilder.bell(l, post + Vector3(0, 2.15, 0), 0.38, CampanaBuilder.BRASS)


static func render_of(rng: RandomNumberGenerator) -> Color:
	return RENDERS[rng.randi() % RENDERS.size()]


# --- The bell-lifts ----------------------------------------------------------------------------------

## A steam lift up a tier's wall: four iron posts in a braced lattice from the foot to above the wall's
## top, a headframe with its great bronze wheel, the engine house at the back with its boiler and
## stack, and a landing out to the rim at the top. The wall's height is found from the land: ahead of
## the piece (+Z) until the land stops rising. The cage (and its counterweight, a bell) are CampanaWar's.
static func bell_lift(b: MapBuilder) -> void:
	var t := b.terrain
	var origin := b.xf.origin
	var fwd := b.xf.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var bottom := origin.y
	var top := bottom
	var reach := 0.0
	for k in range(1, 50):
		var s := k * 0.5
		var p := origin + fwd * s
		var hgt := t.ground_height(p.x, p.z)
		if hgt > top + 0.05:
			top = hgt
			reach = s
		elif s > reach + 3.0 and top > bottom + 3.0:
			break
	var rise := top - bottom
	if rise < 3.0:
		return
	var l := b.mesh()
	var glow := LowPoly.new()
	glow.base = b.xf
	var post := LIFT_POST
	var high := rise + 4.5
	# The footing, and the four posts.
	l.box(Vector3(0, -0.2, 0), Vector3(post * 2.0 + 1.0, 0.6, post * 2.0 + 1.0), ASHLAR_DARK)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			l.prism(Vector3(cx * post, 0, cz * post), Vector3(cx * post, high, cz * post), 0.13, 0.11, 6, CampanaBuilder.IRON)
	# Braced in a lattice on three sides above head height; at the foot the back (-Z) is open, the way in,
	# and the front (+Z) is open where the cage meets the landing.
	var y := 0.0
	var bay := 3.0
	while y + bay <= high - 0.5:
		for side in 3:
			if side == 0 and y < 2.0:
				continue # the way in
			var a := Vector3(-post, y, -post)
			var e := Vector3(post, y, -post)
			if side == 1:
				a = Vector3(-post, y, -post)
				e = Vector3(-post, y, post)
			elif side == 2:
				a = Vector3(post, y, -post)
				e = Vector3(post, y, post)
			l.prism(a, e + Vector3(0, bay, 0), 0.04, 0.04, 4, CampanaBuilder.IRON_LIGHT)
			l.prism(e, a + Vector3(0, bay, 0), 0.04, 0.04, 4, CampanaBuilder.IRON_LIGHT)
			l.prism(a + Vector3(0, bay, 0), e + Vector3(0, bay, 0), 0.06, 0.06, 4, CampanaBuilder.IRON)
		y += bay
	# The headframe: beams across, the great wheel on its axle (across X), its spokes.
	var head := Vector3(0, high + 0.4, 0)
	l.box(head + Vector3(0, -0.3, 0), Vector3(post * 2.0 + 0.6, 0.3, post * 2.0 + 0.6), CampanaBuilder.IRON)
	l.prism(head + Vector3(-post - 0.3, 0.9, 0), head + Vector3(post + 0.3, 0.9, 0), 0.12, 0.12, 6, CampanaBuilder.IRON_LIGHT)
	l.prism(head + Vector3(-0.25, 0.9, 0), head + Vector3(0.25, 0.9, 0), 1.25, 1.25, 16, CampanaBuilder.BRONZE)
	l.prism(head + Vector3(-0.3, 0.9, 0), head + Vector3(0.3, 0.9, 0), 0.95, 0.95, 16, CampanaBuilder.IRON)
	for k in 6:
		var a := TAU * k / 6.0
		l.box(head + Vector3(0.32, 0.9 + sin(a) * 0.5, cos(a) * 0.5), Vector3(0.06, 1.0, 0.1), CampanaBuilder.BRASS, Vector3(rad_to_deg(-a), 0, 0))
	l.gable(head + Vector3(-post - 0.4, 0.0, post + 0.4), head + Vector3(post + 0.4, 0.0, post + 0.4), head + Vector3(0, 2.6, 0), CampanaBuilder.VERDIGRIS)
	l.gable(head + Vector3(post + 0.4, 0.0, -post - 0.4), head + Vector3(-post - 0.4, 0.0, -post - 0.4), head + Vector3(0, 2.6, 0), CampanaBuilder.VERDIGRIS.darkened(0.12))
	glow.box(head + Vector3(0, -0.55, post + 0.3), Vector3(0.35, 0.35, 0.35), CampanaBuilder.LAMP)
	# The cables down to the cage (the cage itself moves).
	for cx: float in [-0.5, 0.5]:
		l.prism(head + Vector3(cx, 0.9, 0), Vector3(cx, 1.0, 0), 0.025, 0.025, 3, CampanaBuilder.IRON_LIGHT)
	# The engine house beside the foot (+X), the way into the cage left open behind (-Z): brick, a
	# copper boiler, its stack, a gauge, its firebox glowing.
	var house := Vector3(post + 1.7, 0, -0.6)
	l.box(house + Vector3(0, 1.3, 0), Vector3(2.4, 2.6, 3.6), CampanaBuilder.BRICK)
	l.box(house + Vector3(0, 2.7, 0), Vector3(2.7, 0.25, 3.9), CampanaBuilder.VERDIGRIS)
	l.prism(house + Vector3(0, 3.2, -1.3), house + Vector3(0, 3.2, 1.3), 0.7, 0.7, 10, CampanaBuilder.COPPER)
	l.prism(house + Vector3(0.6, 2.8, -1.0), house + Vector3(0.6, 7.0, -1.0), 0.22, 0.2, 8, CampanaBuilder.IRON)
	l.prism(house + Vector3(0.6, 7.0, -1.0), house + Vector3(0.6, 7.4, -1.0), 0.32, 0.22, 8, CampanaBuilder.BRASS)
	CampanaBuilder.gear(l, house + Vector3(0, 1.4, -1.85), 0.6, CampanaBuilder.BRASS)
	glow.box(house + Vector3(1.22, 1.3, 0.4), Vector3(0.04, 0.5, 0.7), CampanaBuilder.HOT)
	CampanaBuilder.pipe(l, house + Vector3(-1.0, 3.2, 0), Vector3(post, high - 1.0, 0), 0.09)
	b.solid(house + Vector3(0, 1.3, 0), Vector3(2.4, 2.6, 3.6))
	# The posts block a body, the open sides of the shaft do not (the cage has its own rails).
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			b.solid(Vector3(cx * post, high * 0.5, cz * post), Vector3(0.26, high, 0.26))
	# The landing at the top, out from the cage to the rim, railed.
	var land_from := LIFT_HALF + 0.05
	var land_to := reach + 1.5
	var land_len := land_to - land_from
	var land_mid := Vector3(0, rise - 0.15, land_from + land_len * 0.5)
	l.box(land_mid, Vector3(2.4, 0.3, land_len), CampanaBuilder.OAK)
	for k in int(land_len / 0.5):
		l.box(Vector3(0, rise + 0.02, land_from + 0.25 + k * 0.5), Vector3(2.4, 0.04, 0.06), CampanaBuilder.OAK_DARK)
	b.w.add_ledge(b.xf * Transform3D(Basis.IDENTITY, land_mid + Vector3(0, -0.05, 0)), Vector3(2.4, 0.4, land_len))
	for sx: float in [-1.0, 1.0]:
		l.box(Vector3(sx * 1.2, rise + 1.0, land_mid.z), Vector3(0.06, 0.06, land_len), CampanaBuilder.IRON)
		for k in int(land_len / 1.2) + 1:
			l.box(Vector3(sx * 1.2, rise + 0.5, land_from + k * 1.2), Vector3(0.05, 1.0, 0.05), CampanaBuilder.IRON)
		b.collider(Vector3(sx * 1.25, rise + 0.55, land_mid.z), Vector3(0.12, 1.1, land_len))
	# Lamps at the landing and at the foot.
	for at: Vector3 in [Vector3(1.4, rise + 1.6, land_to - 0.4), Vector3(-post - 0.4, 2.4, post + 0.3)]:
		l.prism(at - Vector3(0, 1.4, 0), at - Vector3(0, 0.2, 0), 0.05, 0.05, 4, CampanaBuilder.IRON)
		glow.box(at, Vector3(0.26, 0.34, 0.26), CampanaBuilder.LAMP)
	b.add(l)
	b.shine(glow)
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(1.4, rise + 1.6, land_to - 0.4), Color(1.0, 0.75, 0.4), 1.4, 60.0)
		b.w.campana_lifts.append({"foot": b.xf.origin, "rise": rise, "basis": b.xf.basis, "landing": b.xf * Vector3(0, rise, land_to)})
	else:
		b.w.show_spot("place", "Bell-lift", origin)


# --- The old gods --------------------------------------------------------------------------------------

## An old god of the archipelago (FontaBuilder.GODS) carved standing at the mountain's foot, `high` tall
## on its plinth, framed by pilasters and an arch cut in the wall behind: bound by the founders, a brass
## gag over its mouth, chains from its arms to the wall, and a bell hung on the chain across its chest.
static func colossus(b: MapBuilder, high: float, variant: int) -> void:
	FontaBuilder.god_statue(b, high, variant, false)
	var s := high / 5.2
	var l := b.mesh()
	# The frame behind: pilasters and an arch, in the founders' ashlar.
	var back := -1.15 * s
	for sx: float in [-1.0, 1.0]:
		var x := sx * 1.55 * s
		var y := 0.0
		var k := 0
		while y < high * 1.02:
			l.box(Vector3(x, y + 0.55, back), Vector3(1.6 if k % 2 == 0 else 1.3, 1.08, 1.4), ASHLAR.darkened(0.04 * (k % 3)))
			y += 1.1
			k += 1
	for k in 9:
		var a := PI * (k + 0.5) / 9.0
		l.box(Vector3(cos(a) * 1.55 * s, high * 1.02 + sin(a) * 1.0 * s, back), Vector3(1.6, 1.0, 1.4), ASHLAR_WARM, Vector3(0, 0, rad_to_deg(a) - 90.0))
	l.box(Vector3(0, high * 0.55, back - 0.6), Vector3(2.9 * s, high * 1.1, 0.5), ROCK.darkened(0.25))
	# The gag over its mouth, riveted.
	var mouth := Vector3(0, 1.2 * s + 3.28 * s, 0.2 * s)
	l.box(mouth, Vector3(0.56 * s, 0.11 * s, 0.46 * s), CampanaBuilder.BRASS)
	for k in 5:
		l.box(mouth + Vector3(-0.2 * s + k * 0.1 * s, 0, 0.235 * s), Vector3(0.03 * s, 0.03 * s, 0.02 * s), CampanaBuilder.BRASS_DARK)
	# Chains: from each arm to the pilaster, and across the chest with the bell on it.
	var chest_y := 1.2 * s + 2.85 * s
	for sx: float in [-1.0, 1.0]:
		_chain(l, Vector3(sx * 0.62 * s, chest_y - 0.4 * s, 0.25 * s), Vector3(sx * 1.45 * s, chest_y + 0.3 * s, back + 0.7), 0.6 * s, s * 0.11)
	var left := Vector3(-0.55 * s, chest_y, 0.32 * s)
	var right := Vector3(0.55 * s, chest_y, 0.32 * s)
	_chain(l, left, right, 0.45 * s, s * 0.09)
	var low := (left + right) * 0.5 + Vector3(0, -0.45 * s, 0.15 * s)
	CampanaBuilder.bell(l, low, 0.42 * s, CampanaBuilder.BRONZE.lerp(CampanaBuilder.VERDIGRIS, 0.3))
	b.add(l)
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(0, high * 0.35, 2.0 * s), Color(0.95, 0.7, 0.45), 2.0, 80.0)


## An iron chain from a to b, sagging `sag` in the middle, of links `link` long, alternately turned.
static func _chain(l: LowPoly, a: Vector3, e: Vector3, sag: float, link: float) -> void:
	var length := a.distance_to(e) + sag
	var n := maxi(4, int(length / link))
	var last := a
	for k in range(1, n + 1):
		var f := float(k) / n
		var p := a.lerp(e, f) + Vector3(0, -sin(f * PI) * sag, 0)
		var mid := (last + p) * 0.5
		var along := (p - last).normalized()
		var basis := Basis.looking_at(along, Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT)
		if k % 2 == 0:
			basis = basis * Basis(Vector3(0, 0, 1), PI * 0.5)
		l.turned_box(mid, Vector3(link * 0.55, link * 0.16, link * 1.05), CampanaBuilder.IRON, basis)
		last = p


# --- The Temple Beneath --------------------------------------------------------------------------------

## The old gods' temple cut into the foot of the Great Face, `width` across, its hall `deep` into the
## rock (+Z is out of the rock): a front of two orders like a tomb in a canyon wall, columns and a
## round shrine over them, all of the living rock; the founders' brass grille across its door and a
## bell hung under its pediment. Inside, a pillared hall to a fallen god's head on an altar, lit by
## braziers. Above the hall the rock is whole again (the terrace on top is the Ringers' Walk).
static func temple_face(b: MapBuilder, width: float, deep: float) -> void:
	var t := b.terrain
	var l := b.mesh()
	var glow := LowPoly.new()
	glow.base = b.xf
	var rng := b.seeded()
	var hw := width * 0.5
	var stone := ROCK.lerp(ASHLAR, 0.55)
	var stone_dark := stone.darkened(0.2)
	var hall_half := width * 0.32 - 0.3
	var hall_high := 9.0
	# The rock over the hall: level with the terrace either side of it. (It was once as high as the next tier behind,
	# and stood over the terrace as a lid with a hole under it.)
	var top := INF
	for sx: float in [-1.0, 1.0]:
		var beside := b.xf * Vector3(sx * (hw + 6.0), 0, -deep * 0.7)
		top = minf(top, t.ground_height(beside.x, beside.z) - b.xf.origin.y)
	# --- The front, lower order: steps, six columns, the door.
	for k in 3:
		l.box(Vector3(0, 0.15 + k * 0.3, 1.6 - k * 0.5), Vector3(width - k * 0.6, 0.3, 1.0), stone.lightened(0.04 * k))
	var col_h := 11.0
	var xs := [-0.75, -0.45, -0.15, 0.15, 0.45, 0.75]
	for f: float in xs:
		var cx := f * width
		l.box(Vector3(cx, 1.15, 0.3), Vector3(1.6, 0.5, 1.6), stone_dark)
		l.prism(Vector3(cx, 1.4, 0.3), Vector3(cx, col_h, 0.3), 0.62, 0.55, 12, stone)
		for k in 6:
			var a := TAU * k / 6.0
			l.prism(Vector3(cx + cos(a) * 0.6, 1.5, 0.3 + sin(a) * 0.6), Vector3(cx + cos(a) * 0.53, col_h - 0.2, 0.3 + sin(a) * 0.53), 0.06, 0.05, 3, stone_dark)
		l.box(Vector3(cx, col_h + 0.25, 0.3), Vector3(1.7, 0.5, 1.7), stone.lightened(0.06))
	# The wall behind the columns, the door in it, and the entablature.
	var door_w := 3.6
	var door_h := 7.0
	for sx: float in [-1.0, 1.0]:
		var span := hw - door_w * 0.5
		l.box(Vector3(sx * (door_w * 0.5 + span * 0.5), col_h * 0.5 + 0.5, -0.6), Vector3(span, col_h + 1.0, 1.0), stone_dark)
		b.solid(Vector3(sx * (door_w * 0.5 + span * 0.5), col_h * 0.5 + 0.5, -0.6), Vector3(span, col_h + 1.0, 1.0))
	l.box(Vector3(0, (door_h + col_h + 1.0) * 0.5, -0.6), Vector3(door_w, col_h + 1.0 - door_h, 1.0), stone_dark)
	b.solid(Vector3(0, (door_h + col_h + 1.0) * 0.5, -0.6), Vector3(door_w, col_h + 1.0 - door_h, 1.0))
	l.box(Vector3(0, door_h + 0.3, -0.05), Vector3(door_w + 0.8, 0.6, 0.3), stone.lightened(0.05))
	# The founders' grille across the door, open: its two leaves swung back against the wall.
	for sx: float in [-1.0, 1.0]:
		var leaf := Vector3(sx * (door_w * 0.5 + 0.9), door_h * 0.5, 0.0)
		for k in 5:
			l.box(leaf + Vector3(sx * (-0.7 + k * 0.35), 0, 0), Vector3(0.06, door_h, 0.06), CampanaBuilder.BRASS_DARK)
		for k in 4:
			l.box(leaf + Vector3(0, -door_h * 0.5 + 0.6 + k * 2.0, 0), Vector3(1.5, 0.08, 0.08), CampanaBuilder.BRASS)
	var ent := col_h + 0.5
	l.box(Vector3(0, ent + 0.9, 0.3), Vector3(width + 0.6, 1.8, 2.0), stone)
	l.box(Vector3(0, ent + 1.9, 0.4), Vector3(width + 1.2, 0.3, 2.2), stone.lightened(0.08))
	# The frieze: the five gods' signs in relief.
	for k in 5:
		var fx := (-0.4 + k * 0.2) * width
		l.box(Vector3(fx, ent + 0.9, 1.33), Vector3(1.4, 1.1, 0.1), stone.lightened(0.12))
		l.box(Vector3(fx, ent + 0.9, 1.4), Vector3(0.5 + 0.15 * k, 0.5, 0.08), stone_dark, Vector3(0, 0, 45.0 * k))
	# --- The upper order: a round shrine between two half-pediments, columns either side.
	var up := ent + 2.1
	var up_h := 9.0
	l.box(Vector3(0, up + up_h * 0.5, -0.4), Vector3(width - 2.0, up_h, 1.0), stone_dark)
	for sx: float in [-1.0, 1.0]:
		for f: float in [0.28, 0.42]:
			var cx := sx * f * width
			l.prism(Vector3(cx, up, 0.1), Vector3(cx, up + up_h - 1.0, 0.1), 0.45, 0.4, 10, stone)
			l.box(Vector3(cx, up + up_h - 0.8, 0.1), Vector3(1.2, 0.4, 1.2), stone.lightened(0.06))
		var half_ped := Vector3(sx * 0.35 * width, up + up_h - 0.5, 0.5)
		l.gable(half_ped + Vector3(-sx * 2.6, 0, 0), half_ped + Vector3(sx * 2.6, 0, 0), half_ped + Vector3(-sx * 2.6, 2.6, 0), stone.lightened(0.04))
	var tholos := Vector3(0, up, 0.6)
	l.prism(tholos, tholos + Vector3(0, 0.6, 0), 3.0, 3.0, 14, stone.lightened(0.05))
	for k in 8:
		var a := PI + PI * (k + 0.5) / 8.0
		l.prism(tholos + Vector3(cos(a) * 2.6, 0.6, -sin(a) * 2.6), tholos + Vector3(cos(a) * 2.6, up_h - 1.4, -sin(a) * 2.6), 0.3, 0.27, 8, stone)
	l.prism(tholos + Vector3(0, up_h - 1.4, 0), tholos + Vector3(0, up_h - 0.6, 0), 3.1, 3.1, 14, stone.lightened(0.06))
	l.prism(tholos + Vector3(0, up_h - 0.6, 0), tholos + Vector3(0, up_h + 1.6, 0), 3.0, 0.4, 14, stone)
	# In the shrine, an old god's figure, worn away; over it the founders hung their bell.
	l.prism(tholos + Vector3(0, 0.6, -0.6), tholos + Vector3(0, up_h - 2.6, -0.6), 0.8, 0.6, 8, stone.lightened(0.1))
	l.ovoid(tholos + Vector3(0, up_h - 2.2, -0.6), Vector3(0.6, 0.75, 0.6), stone.lightened(0.1), stone, 3, 8)
	CampanaBuilder.bell(l, Vector3(0, ent - 0.2, 1.0), 1.6, CampanaBuilder.BRONZE.lerp(CampanaBuilder.VERDIGRIS, 0.35))
	l.box(Vector3(0, ent + 0.0, 0.9), Vector3(0.3, 0.3, 1.2), CampanaBuilder.IRON)
	# The living rock round and over the front, up to the terrace: blocks and ledges, never a flat panel.
	var face_top := up + up_h + 1.8
	var rock := face_top
	while rock < top - 0.4:
		var tall := minf(2.4, top - rock)
		for k in 6:
			var rx := -hw - 1.0 + (k + rng.randf_range(0.2, 0.8)) * (width + 2.0) / 6.0
			l.box(Vector3(rx, rock + tall * 0.5, -0.9 + rng.randf_range(-0.3, 0.2)), Vector3((width + 2.0) / 6.0 + 0.8, tall, 2.4), ROCK.darkened(rng.randf_range(0.0, 0.12)), Vector3(0, rng.randf_range(-4, 4), rng.randf_range(-3, 3)))
		rock += tall
	# The rock that stays whole over the hall: solid up to the terrace, its top paved like the terrace.
	# As wide and as deep as the way cut in the land for the hall, whose banks fall away for some metres past it:
	# a narrower plug left a shaft either side and behind, down to the hall's foot (LL-102).
	var plug_len := deep + 6.0
	var plug_z := -plug_len * 0.5 - 0.4
	var plug_w := width + 1.4
	var plug_mid_y := (hall_high + top) * 0.5
	b.solid(Vector3(0, plug_mid_y, plug_z), Vector3(plug_w, top - hall_high, plug_len))
	l.box(Vector3(0, top - 0.06, plug_z), Vector3(plug_w + 0.2, 0.14, plug_len + 0.2), ASHLAR_DARK)
	b.collider(Vector3(0, top - 0.1, plug_z), Vector3(plug_w + 0.2, 0.2, plug_len + 0.2))
	# --- The hall: the Founders' Sanctuary, where the old gods were kept when the bell-founders came.
	# Ashlar walls with lamp-lit niches, a coffered ceiling on two rows of columns, a floor laid in rings
	# like a bell's mouth, and at the back the Wall of the Five: each god's sign in bronze round the
	# old god's head on its dais, braziers burning either side. CampanaWar heals anyone resting in it.
	b._plant_rooms.append({"inverse": b.xf.translated_local(Vector3(0, 0, (-deep + 6.0) * 0.5)).affine_inverse(), "half": Vector2(hw + 1.0, (deep + 6.0) * 0.5)})
	var hall_len := deep - 1.1
	var hall_mid := -1.1 - hall_len * 0.5
	var back := -deep
	var wall_col := ASHLAR_DARK.lerp(stone, 0.4)
	var ceil_y := hall_high - 0.6
	for sx: float in [-1.0, 1.0]:
		var wx := sx * (hall_half + 0.4)
		b.solid(Vector3(wx, hall_high * 0.5, hall_mid), Vector3(0.8, hall_high, hall_len))
		# The wall in courses, a plinth along its foot and a cornice under the ceiling.
		for k in 7:
			var cy := 0.6 + k * 1.15
			l.box(Vector3(wx, cy, hall_mid), Vector3(0.8, 1.12, hall_len), wall_col.darkened(0.04 * (k % 2)))
		l.box(Vector3(wx - sx * 0.45, 0.3, hall_mid), Vector3(0.2, 0.6, hall_len), stone_dark)
		l.box(Vector3(wx - sx * 0.5, ceil_y - 0.2, hall_mid), Vector3(0.3, 0.4, hall_len), stone.lightened(0.06))
		# Two niches each side, a lamp burning in each, and a bronze bell in relief between them.
		for k in 2:
			var nz := -3.2 - k * 4.0
			l.box(Vector3(wx - sx * 0.38, 3.0, nz), Vector3(0.1, 3.2, 1.6), CampanaBuilder.WINDOW_DARK)
			for a in 5:
				var ang := PI * (a + 0.5) / 5.0
				l.box(Vector3(wx - sx * 0.42, 4.6 + sin(ang) * 0.5, nz + cos(ang) * 0.85), Vector3(0.12, 0.22, 0.4), stone.lightened(0.08), Vector3(rad_to_deg(ang) - 90.0, 0, 0))
			l.box(Vector3(wx - sx * 0.5, 1.45, nz), Vector3(0.4, 0.12, 1.2), stone.lightened(0.05))
			glow.box(Vector3(wx - sx * 0.55, 1.75, nz), Vector3(0.2, 0.4, 0.2), CampanaBuilder.LAMP)
			l.prism(Vector3(wx - sx * 0.55, 1.5, nz), Vector3(wx - sx * 0.55, 1.6, nz), 0.18, 0.12, 6, CampanaBuilder.BRASS_DARK)
			if not b.is_preview:
				b.w.add_glow(b.xf * Vector3(wx - sx * 0.9, 2.0, nz), Color(1.0, 0.7, 0.38), 1.6, 70.0)
		var relief := Vector3(wx - sx * 0.42, 4.0, -5.2)
		l.box(relief, Vector3(0.08, 2.2, 1.6), stone.lightened(0.1))
		l.prism(relief + Vector3(-sx * 0.05, 0.9, 0), relief + Vector3(-sx * 0.05, -0.6, 0), 0.25, 0.65, 8, CampanaBuilder.BRONZE)
	# The back wall: the Wall of the Five.
	b.solid(Vector3(0, hall_high * 0.5, back + 0.2), Vector3(hall_half * 2.0 + 1.6, hall_high, 0.8))
	for k in 7:
		l.box(Vector3(0, 0.6 + k * 1.15, back + 0.2), Vector3(hall_half * 2.0 + 1.6, 1.12, 0.8), wall_col.darkened(0.05 + 0.03 * (k % 2)))
	var gods := ["founders", "thaleon", "venadora", "pelagros", "alquimelea"]
	for k in 5:
		var a := PI * (0.12 + 0.76 * k / 4.0)
		var at := Vector3(cos(a) * 4.0, 3.6 + sin(a) * 3.0, back + 0.65)
		var mark := god_of(gods[k])
		l.prism(at + Vector3(0, 0, -0.05), at + Vector3(0, 0, 0.05), 0.95, 0.95, 10, stone.lightened(0.1))
		god_sign(l, str(mark["sign"]), at + Vector3(0, 0, 0.08), 0.75, mark["bronze"])
	# The ceiling: beams over the columns and across, coffers dark between them.
	l.box(Vector3(0, ceil_y + 0.35, hall_mid), Vector3(hall_half * 2.0 + 1.6, 0.3, hall_len + 0.4), CampanaBuilder.WINDOW_DARK)
	for k in 5:
		var bz := -1.4 - k * (hall_len - 0.6) / 4.0
		l.box(Vector3(0, ceil_y, bz), Vector3(hall_half * 2.0, 0.4, 0.4), stone)
	for f: float in [-0.5, 0.5]:
		l.box(Vector3(f * hall_half, ceil_y, hall_mid), Vector3(0.4, 0.4, hall_len), stone)
	for sx: float in [-1.0, 1.0]:
		for k in 4:
			var cz := -1.4 - (k + 0.5) * (hall_len - 0.6) / 4.0
			for f: float in [0.0, 0.75]:
				l.box(Vector3(sx * hall_half * (0.25 + f * 0.67), ceil_y + 0.12, cz), Vector3(1.4, 0.1, 1.4), CampanaBuilder.BRASS_DARK.darkened(0.3))
	# The floor, laid in rings round a bronze bell set in it.
	l.box(Vector3(0, 0.02, hall_mid), Vector3(hall_half * 2.0, 0.04, hall_len), stone.darkened(0.25))
	var ring_at := Vector3(0, 0.03, hall_mid + 0.6)
	for k in 4:
		var r := 3.6 - k * 0.85
		l.prism(ring_at + Vector3(0, k * 0.004, 0), ring_at + Vector3(0, k * 0.004 + 0.02, 0), r, r, 16, stone.lightened(0.08) if k % 2 == 0 else stone_dark.darkened(0.1))
	l.prism(ring_at + Vector3(0, 0.02, 0), ring_at + Vector3(0, 0.05, 0), 0.7, 0.7, 12, CampanaBuilder.BRONZE)
	# The columns: two rows of three, on bases, fluted, under capitals.
	for sx: float in [-1.0, 1.0]:
		for k in 3:
			var cz := -2.6 - k * (hall_len - 2.4) / 2.0
			var cx := sx * hall_half * 0.5
			l.box(Vector3(cx, 0.25, cz), Vector3(1.1, 0.5, 1.1), stone_dark)
			l.prism(Vector3(cx, 0.5, cz), Vector3(cx, ceil_y - 0.5, cz), 0.42, 0.38, 10, stone)
			for f in 5:
				var fa := TAU * f / 5.0
				l.prism(Vector3(cx + cos(fa) * 0.4, 0.6, cz + sin(fa) * 0.4), Vector3(cx + cos(fa) * 0.36, ceil_y - 0.6, cz + sin(fa) * 0.36), 0.05, 0.04, 3, stone_dark)
			l.box(Vector3(cx, ceil_y - 0.35, cz), Vector3(1.2, 0.4, 1.2), stone.lightened(0.06))
			b.solid(Vector3(cx, hall_high * 0.5, cz), Vector3(0.8, hall_high, 0.8))
	# The dais at the back, two steps up, the old god's head on it; braziers either side.
	l.box(Vector3(0, 0.15, back + 2.0), Vector3(7.0, 0.3, 3.4), stone)
	l.box(Vector3(0, 0.45, back + 1.6), Vector3(5.0, 0.3, 2.6), stone.lightened(0.04))
	b.collider(Vector3(0, 0.15, back + 2.0), Vector3(7.0, 0.3, 3.4))
	b.collider(Vector3(0, 0.45, back + 1.6), Vector3(5.0, 0.3, 2.6))
	l.box(Vector3(0, 0.9, back + 1.6), Vector3(3.0, 0.9, 1.4), stone)
	b.solid(Vector3(0, 0.9, back + 1.6), Vector3(3.0, 1.8, 1.4))
	for sx: float in [-1.0, 1.0]:
		var fire := Vector3(sx * 3.0, 0.6, back + 1.8)
		l.prism(fire, fire + Vector3(0, 0.9, 0), 0.2, 0.2, 6, CampanaBuilder.BRONZE.darkened(0.2))
		l.prism(fire + Vector3(0, 0.9, 0), fire + Vector3(0, 1.3, 0), 0.3, 0.55, 8, CampanaBuilder.BRONZE)
		glow.ovoid(fire + Vector3(0, 1.55, 0), Vector3(0.4, 0.5, 0.4), CampanaBuilder.HOT, CampanaBuilder.HOT, 3, 6)
		if not b.is_preview:
			b.w.add_glow(b.xf * (fire + Vector3(0, 1.9, 0)), Color(1.0, 0.6, 0.3), 2.6, 120.0)
	# Hanging censers in the aisle.
	for k in 2:
		var at := Vector3(0, ceil_y - 2.2, -3.0 - k * 3.6)
		l.prism(at + Vector3(0, 0.3, 0), at + Vector3(0, 2.0, 0), 0.02, 0.02, 3, CampanaBuilder.IRON)
		l.ovoid(at, Vector3(0.3, 0.3, 0.3), CampanaBuilder.BRASS, CampanaBuilder.BRASS_DARK, 3, 8)
		glow.box(at + Vector3(0, -0.05, 0), Vector3(0.24, 0.1, 0.24), CampanaBuilder.HOT)
	if not b.is_preview:
		b.w.campana_sanctuary = {"inverse": b.xf.translated_local(Vector3(0, 0, hall_mid)).affine_inverse(), "half": Vector2(hall_half, hall_len * 0.5),
			"at": b.xf * Vector3(0, 0, hall_mid)}
	b.add(l)
	b.shine(glow)
	var keep := b.xf
	b.stand_at(keep * Transform3D(Basis(Vector3.UP, PI * 0.08), Vector3(0, 1.8, -deep + 1.6)))
	FontaBuilder.god_head(b, 2.6, 3)
	b.stand_at(keep)
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(0, ent - 2.0, 2.4), Color(1.0, 0.72, 0.42), 3.0, 120.0)


# --- The Bell Bridge -----------------------------------------------------------------------------------

## The bridge from the Lower Ring to the Hermitage Crag: an oak deck on iron hangers from two great
## chains, a stone gate at each end with a bell in its arch, bells hung under the deck all along, and
## railings either side (Terrain.bridge gives its ends and its deck's height).
static func bell_bridge(b: MapBuilder) -> void:
	var t := b.terrain
	var data := {}
	var near := INF
	for d: Dictionary in t.bridges():
		var mid: Vector2 = (Vector2(d["a"]) + Vector2(d["b"])) * 0.5
		var dist := mid.distance_to(Vector2(b.xf.origin.x, b.xf.origin.z))
		if dist < near:
			near = dist
			data = d
	if data.is_empty():
		return
	var from: Vector2 = data["a"]
	var to: Vector2 = data["b"]
	var along := (to - from).normalized()
	var yaw := atan2(along.x, along.y)
	var length := from.distance_to(to)
	var half := BRIDGE_HALF
	var side := Vector3(along.y, 0, -along.x)
	var l := LowPoly.built()
	var glow := LowPoly.new()
	const STEP := 0.6
	var parts := maxi(2, int(length / STEP))
	var last := Vector3.ZERO
	var deck_at := func(s: float) -> Vector3:
		var p := from.lerp(to, s)
		return Vector3(p.x, t.deck_y(data, s), p.y)
	for n in parts + 1:
		var s := float(n) / parts
		var at: Vector3 = deck_at.call(s)
		if n > 0:
			var mid := (last + at) * 0.5
			var run := at - last
			var basis := Basis.looking_at(run.normalized(), Vector3.UP)
			b.w.add_ledge(Transform3D(basis, mid + Vector3.DOWN * 0.2), Vector3(half * 2.0, 0.4, run.length() + 0.05))
			for g: float in [-1.0, 1.0]:
				b.w.add_collider_xf(Transform3D(basis, mid + side * g * (half + 0.05) + Vector3.UP * 0.6), Vector3(0.1, 1.2, run.length() + 0.05))
			l.turned_box(mid + Vector3.DOWN * 0.05, Vector3(half * 2.0, 0.1, run.length() * 0.85), CampanaBuilder.OAK.lightened(0.06 * ((n % 3) - 1)), basis)
			for g: float in [-1.0, 1.0]:
				l.prism(last + side * g * half + Vector3.DOWN * 0.2, at + side * g * half + Vector3.DOWN * 0.2, 0.09, 0.09, 4, CampanaBuilder.IRON)
				l.prism(last + side * g * half + Vector3.UP * 1.1, at + side * g * half + Vector3.UP * 1.1, 0.04, 0.04, 4, CampanaBuilder.BRASS_DARK)
		last = at
	# The gates at the ends, and the chains slung between them.
	var tops: Array[Vector3] = []
	for s: float in [0.0, 1.0]:
		var e: Vector3 = deck_at.call(s)
		var outward := Vector3(along.x, 0, along.y) * (-1.0 if s == 0.0 else 1.0)
		var gate := e + outward * 0.8
		for g: float in [-1.0, 1.0]:
			var pier := gate + side * g * (half + 0.8)
			l.box(pier + Vector3(0, 3.5, 0), Vector3(1.3, 8.0, 1.3), ASHLAR, Vector3(0, rad_to_deg(yaw), 0))
			l.box(pier + Vector3(0, 7.7, 0), Vector3(1.6, 0.4, 1.6), COPING, Vector3(0, rad_to_deg(yaw), 0))
			b.w.add_solid_xf(Transform3D(Basis(Vector3.UP, yaw), pier + Vector3(0, 3.5, 0)), Vector3(1.3, 8.0, 1.3))
			glow.box(pier + Vector3(0, 8.2, 0), Vector3(0.35, 0.45, 0.35), CampanaBuilder.LAMP)
		for k in 7:
			var a := PI * (k + 0.5) / 7.0
			l.turned_box(gate + side * cos(a) * (half + 0.8) + Vector3(0, 5.6 + sin(a) * 1.2, 0), Vector3(1.0, 0.6, 1.2), ASHLAR_WARM, Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), a - PI * 0.5))
		CampanaBuilder.bell(l, gate + Vector3(0, 6.4, 0), 0.9, CampanaBuilder.BRONZE)
		for g: float in [-1.0, 1.0]:
			tops.append(gate + side * g * (half + 0.8) + Vector3(0, 7.4, 0))
	for g in 2:
		var a := tops[g]
		var e := tops[2 + g]
		var prev := a
		for k in range(1, 25):
			var f := k / 24.0
			var deck: Vector3 = deck_at.call(f)
			var chain := a.lerp(e, f)
			chain.y = lerpf(a.y, e.y, f) - sin(f * PI) * (lerpf(a.y, e.y, f) - deck.y - 1.4)
			l.prism(prev, chain, 0.12, 0.12, 5, CampanaBuilder.IRON)
			var gs := -1.0 if g == 0 else 1.0
			if k < 24:
				l.prism(chain, deck + side * gs * half + Vector3(0, -0.1, 0), 0.03, 0.03, 3, CampanaBuilder.IRON_LIGHT)
			if k % 4 == 2:
				CampanaBuilder.bell(l, deck + side * gs * (half + 0.1) + Vector3(0, -0.3, 0), 0.45, CampanaBuilder.BRASS.darkened(0.1))
			prev = chain
	# Flat steps at each end, onto the land.
	for s: float in [0.0, 1.0]:
		var p := from.lerp(to, s)
		var out := along * (-1.0 if s == 0.0 else 1.0)
		var flat := Vector3(p.x + out.x * 1.0, t.deck_y(data, s) - 0.2, p.y + out.y * 1.0)
		b.w.add_ledge(Transform3D(Basis(Vector3.UP, yaw), flat), Vector3(half * 2.0, 0.4, 2.4))
	b.add(l)
	var keep := b.xf
	b.stand_at(Transform3D.IDENTITY)
	b.shine(glow)
	b.stand_at(keep)
	if not b.is_preview:
		for s: float in [0.0, 1.0]:
			b.w.add_glow(deck_at.call(s) + Vector3(0, 8.0, 0), Color(1.0, 0.75, 0.4), 1.4, 60.0)


# --- The gods' bells -------------------------------------------------------------------------------

## The five bells of Campanara's towers, each cast against one god of the archipelago: its bronze, the
## colour of its spire, and the sign on its finial and its crown.
const GOD_BELLS := {
	"founders": {"bronze": Color(0.82, 0.62, 0.27), "spire": Color(0.36, 0.56, 0.48), "sign": "gear"},
	"thaleon": {"bronze": Color(0.34, 0.52, 0.48), "spire": Color(0.24, 0.42, 0.46), "sign": "trident"},
	"venadora": {"bronze": Color(0.42, 0.32, 0.2), "spire": Color(0.22, 0.27, 0.22), "sign": "antlers"},
	"pelagros": {"bronze": Color(0.9, 0.7, 0.3), "spire": Color(0.78, 0.58, 0.24), "sign": "horn"},
	"alquimelea": {"bronze": Color(0.46, 0.32, 0.5), "spire": Color(0.36, 0.26, 0.44), "sign": "flask"},
}


static func god_of(god: String) -> Dictionary:
	return GOD_BELLS.get(god, GOD_BELLS["founders"])


## A god's bell to swing at run time, its pivot (the yoke) at the origin: the bell in the god's bronze,
## a band round its waist, and the god's sign standing on its crown.
static func god_bell_mesh(god: String, size: float) -> Mesh:
	var d := god_of(god)
	var bronze: Color = d["bronze"]
	var l := LowPoly.built()
	l.box(Vector3(0, 0.06, 0), Vector3(size * 1.5, size * 0.14, size * 0.22), CampanaBuilder.OAK_DARK)
	CampanaBuilder.bell(l, Vector3(0, -0.02, 0), size, bronze)
	l.prism(Vector3(0, -size * 0.58, 0), Vector3(0, -size * 0.66, 0), size * 0.62 * 0.66, size * 0.62 * 0.7, 12, bronze.lightened(0.25))
	god_sign(l, str(d["sign"]), Vector3(0, -size * 0.66, size * 0.43), size * 0.3, bronze.lightened(0.3))
	return l.commit()


## A god's sign, `s` tall, standing at `at` and facing +Z: the founders' gear, Thaleon's trident,
## Venadora's antlers, Pelagros's horn of plenty, Al'quimelea's flask.
static func god_sign(l: LowPoly, kind: String, at: Vector3, s: float, col: Color) -> void:
	match kind:
		"trident":
			l.prism(at - Vector3(0, s * 0.6, 0), at + Vector3(0, s * 0.5, 0), s * 0.05, s * 0.05, 4, col)
			l.box(at + Vector3(0, s * 0.3, 0), Vector3(s * 0.6, s * 0.06, s * 0.06), col)
			for x: float in [-0.3, 0.0, 0.3]:
				l.prism(at + Vector3(x * s, s * 0.3, 0), at + Vector3(x * s, s * 0.7, 0), s * 0.04, s * 0.01, 4, col)
		"antlers":
			for sx: float in [-1.0, 1.0]:
				var base := at + Vector3(sx * s * 0.1, 0, 0)
				var tip := base + Vector3(sx * s * 0.35, s * 0.6, 0)
				l.prism(base, tip, s * 0.05, s * 0.02, 4, col)
				for k in 2:
					var f := 0.4 + k * 0.3
					var p := base.lerp(tip, f)
					l.prism(p, p + Vector3(sx * s * 0.05, s * 0.25, s * 0.05), s * 0.03, s * 0.01, 3, col)
		"horn":
			var last := at + Vector3(-s * 0.3, -s * 0.2, 0)
			for k in range(1, 6):
				var f := k / 5.0
				var p := at + Vector3(-s * 0.3 + f * s * 0.55, -s * 0.2 + sin(f * PI * 0.8) * s * 0.45, 0)
				l.prism(last, p, s * (0.03 + 0.04 * (f - 0.2)), s * (0.03 + 0.04 * f), 6, col)
				last = p
			for k in 3:
				l.ovoid(last + Vector3((k - 1) * s * 0.07, s * 0.05, 0), Vector3.ONE * s * 0.06, col.lightened(0.2), col, 2, 5)
		"flask":
			l.ovoid(at, Vector3(s * 0.22, s * 0.22, s * 0.22), col, col.darkened(0.2), 3, 8)
			l.prism(at + Vector3(0, s * 0.18, 0), at + Vector3(0, s * 0.5, 0), s * 0.07, s * 0.06, 6, col)
		_:
			CampanaBuilder.gear(l, at, s * 0.45, col, 8)


## The finial on a god's tower: the god's sign, large, on a rod over the spire.
static func finial(l: LowPoly, god: String, top: Vector3) -> void:
	var d := god_of(god)
	l.prism(top, top + Vector3(0, 1.0, 0), 0.07, 0.05, 4, CampanaBuilder.BRASS_DARK)
	god_sign(l, str(d["sign"]), top + Vector3(0, 1.6, 0), 1.6, CampanaBuilder.BRASS)


## A lift's cage, its floor at the origin: an oak floor on an iron frame, brass bars on its sides, its
## two ends open (gates of bars that close while it moves are its collision only), a copper roof with
## the lamp under it, and the cable's shackle.
static func lift_cage_mesh() -> Mesh:
	var l := LowPoly.built()
	var glow := LowPoly.new()
	var half := LIFT_HALF
	var high := 2.6
	l.box(Vector3(0, -0.15, 0), Vector3(half * 2.0, 0.3, half * 2.0), CampanaBuilder.IRON)
	l.box(Vector3(0, 0.02, 0), Vector3(half * 2.0 - 0.2, 0.06, half * 2.0 - 0.2), CampanaBuilder.OAK)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			l.box(Vector3(cx * (half - 0.05), high * 0.5, cz * (half - 0.05)), Vector3(0.1, high, 0.1), CampanaBuilder.BRASS_DARK)
		for k in 7:
			l.box(Vector3(cx * (half - 0.05), high * 0.5, -half + 0.3 + k * (half * 2.0 - 0.6) / 6.0), Vector3(0.04, high, 0.04), CampanaBuilder.BRASS)
		l.box(Vector3(cx * (half - 0.05), 1.2, 0), Vector3(0.08, 0.08, half * 2.0), CampanaBuilder.BRASS)
		l.box(Vector3(cx * (half - 0.05), high, 0), Vector3(0.1, 0.1, half * 2.0), CampanaBuilder.BRASS_DARK)
	for cz: float in [-1.0, 1.0]:
		l.box(Vector3(0, high, cz * (half - 0.05)), Vector3(half * 2.0, 0.1, 0.1), CampanaBuilder.BRASS_DARK)
	_quad(l, Vector3(-half - 0.1, high + 0.05, half + 0.1), Vector3(half + 0.1, high + 0.05, half + 0.1), Vector3(0.0, high + 0.7, 0.0), Vector3(0.0, high + 0.7, 0.0), CampanaBuilder.VERDIGRIS)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var b := TAU * (k + 1) / 4.0 + PI * 0.25
		l.gable(Vector3(cos(a), 0, sin(a)) * (half + 0.15) * 1.414 + Vector3(0, high + 0.05, 0), Vector3(cos(b), 0, sin(b)) * (half + 0.15) * 1.414 + Vector3(0, high + 0.05, 0), Vector3(0, high + 0.8, 0), CampanaBuilder.VERDIGRIS.darkened(0.06 * (k % 2)))
	l.prism(Vector3(0, high + 0.8, 0), Vector3(0, high + 1.2, 0), 0.12, 0.12, 6, CampanaBuilder.IRON)
	glow.box(Vector3(0, high - 0.25, 0), Vector3(0.3, 0.3, 0.3), CampanaBuilder.LAMP)
	var m := l.commit()
	var g := glow.commit()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g.surface_get_arrays(0))
	m.surface_set_material(1, MesenllaBuilder.glow_material())
	return m
