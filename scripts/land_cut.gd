class_name LandCut
## A land of levels (Endins): each place of it lies on one of its surfaces (a terrace, a road, a stair, a square), and
## where two of them meet at different heights there is a wall between them. A grid of heights cannot say that: it joins
## one level to the next by a slope two metres wide, and what is set before it to hide it stands open at its ends
## (LL-149). So the squares of the land that a border crosses are cut along it: each piece of ground at its own height to
## its very edge, and the wall between them drawn, struck and planned round from the same line. Closed by construction.

const FLOATS := 12 # of a border: P and Q (x, z); the height of A at each, and of B; which way B lies (x, z); A and B
const STEP := 0.5 # higher than this one does not walk up
const PLANNED := 0.06 # and nobody plans a way over more than this: it stops a body, and beside a stair a kerb becomes a wall within a stride


## Works out the cuts of a land whose heights are already on the grid (Terrain.bake).
static func run(t: Terrain) -> void:
	var n := t.vertices_per_side
	var half := float(t.half_extent)
	var tier := PackedInt32Array()
	tier.resize(n * n)
	for j in n:
		for i in n:
			tier[j * n + i] = t.tier.call(i * Terrain.CELL - half, j * Terrain.CELL - half)
	var crossed := {} # an edge -> where its border is
	var mixed := PackedByteArray()
	mixed.resize(n * n)
	var pieces := {}
	var borders := PackedFloat32Array()
	for j in n - 1:
		for i in n - 1:
			var k := j * n + i
			var ids := [k, k + 1, k + n + 1, k + n]
			var a := tier[ids[0]]
			if a == tier[ids[1]] and a == tier[ids[2]] and a == tier[ids[3]]:
				continue
			mixed[k] = 1
			_cut(t, tier, ids, crossed, pieces, k, borders)
	t.mixed = mixed
	t.pieces = pieces
	t.borders = borders


static func _spot(t: Terrain, id: int) -> Vector2:
	return Vector2(id % t.vertices_per_side, id / t.vertices_per_side) * Terrain.CELL - Vector2.ONE * float(t.half_extent)


## Where along an edge its first corner's surface ends. Both squares that share it ask the same, and get the same.
static func _crossing(t: Terrain, tier: PackedInt32Array, a: int, b: int, crossed: Dictionary) -> Vector2:
	var lo := mini(a, b)
	var hi := maxi(a, b)
	var key := Vector2i(lo, hi)
	if crossed.has(key):
		return crossed[key]
	var p := _spot(t, lo)
	var q := _spot(t, hi)
	var from := 0.0
	var to := 1.0
	for s in 9:
		var m := (from + to) * 0.5
		var at := p.lerp(q, m)
		if t.tier.call(at.x, at.y) == tier[lo]:
			from = m
		else:
			to = m
	var out := p.lerp(q, clampf((from + to) * 0.5, 0.02, 0.98))
	crossed[key] = out
	return out


static func _cut(t: Terrain, tier: PackedInt32Array, ids: Array, crossed: Dictionary, pieces: Dictionary, cell: int, borders: PackedFloat32Array) -> void:
	# Round the square: its corners, and between two of different surfaces the place where one gives way to the other.
	var ring: Array = [] # [where, its surface or -99 for a crossing]
	var at_cross := PackedInt32Array()
	for c in 4:
		ring.append([_spot(t, ids[c]), tier[ids[c]]])
		if tier[ids[c]] != tier[ids[(c + 1) % 4]]:
			at_cross.append(ring.size())
			ring.append([_crossing(t, tier, ids[c], ids[(c + 1) % 4], crossed), -99])
	var many := at_cross.size()
	var hub := _spot(t, ids[0]) + Vector2.ONE * Terrain.CELL * 0.5
	var tris := PackedVector3Array()
	# Two corners across from one another on the same surface: are they one piece through the middle, or two? The land's own
	# rule says, there. (Left in two, a narrow terrace comes apart into pits with walls all round.)
	var through := -1
	if many == 4:
		var there: int = t.tier.call(hub.x, hub.y)
		for x in 2:
			if ring[(at_cross[x] + 1) % ring.size()][1] == there and ring[(at_cross[x + 2] + 1) % ring.size()][1] == there:
				through = x
	for s in many: # the piece from one crossing to the next
		var points: Array[Vector2] = []
		var k := at_cross[s]
		var last := at_cross[(s + 1) % many]
		var on := 0
		points.append(ring[k][0])
		while true:
			k = (k + 1) % ring.size()
			points.append(ring[k][0])
			if k == last:
				break
			on = ring[k][1]
		if through >= 0 and s % 2 != through: # cut off by one line; what is left of its quarter is the others'
			var others: int = t.tier.call(hub.x, hub.y)
			for q in range(1, points.size() - 1):
				_ground(tris, _on(t, on, points[0]), _on(t, on, points[q]), _on(t, on, points[q + 1]))
			_ground(tris, _on(t, others, points[0]), _on(t, others, points[-1]), _on(t, others, hub))
			_border(t, borders, points[0], points[-1], on, others, points)
			continue
		if many > 2:
			points.append(hub)
		var solid: Array[Vector3] = []
		for p in points:
			solid.append(Vector3(p.x, t.tier_height.call(on, p.x, p.y), p.y))
		for q in range(1, solid.size() - 1):
			if many > 2: # (fanned from the middle of the square: all it sees)
				if q < solid.size() - 1:
					_ground(tris, solid[-1], solid[q - 1], solid[q])
			else:
				_ground(tris, solid[0], solid[q], solid[q + 1])
		# And the border at this piece's first crossing: between it and the piece before it.
		if many == 2 and s == 1 or through >= 0:
			continue
		var before: int = ring[posmod(at_cross[s] - 1, ring.size())][1]
		var p: Vector2 = points[0]
		var q: Vector2 = hub if many > 2 else points[-1]
		_border(t, borders, p, q, on, before, points)
	pieces[cell] = tris


static func _on(t: Terrain, tier: int, p: Vector2) -> Vector3:
	return Vector3(p.x, t.tier_height.call(tier, p.x, p.y), p.y)


static func _ground(tris: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).length_squared() < 0.00000001:
		return
	if (b - a).cross(c - a).y > 0.0: # (clockwise from above is its front, as every face here)
		var x := b
		b = c
		c = x
	tris.append(a)
	tris.append(b)
	tris.append(c)


static func _border(t: Terrain, out: PackedFloat32Array, p: Vector2, q: Vector2, a: int, b: int, of_a: Array[Vector2]) -> void:
	if a < 0 or b < 0 or p.distance_squared_to(q) < 0.000001:
		return
	var way := Vector2(-(q - p).y, (q - p).x).normalized()
	var mid := Vector2.ZERO
	for x in of_a:
		mid += x / of_a.size()
	if way.dot(mid - p) > 0.0:
		way = -way
	out.append_array([p.x, p.y, q.x, q.y, t.tier_height.call(a, p.x, p.y), t.tier_height.call(a, q.x, q.y), t.tier_height.call(b, p.x, p.y), t.tier_height.call(b, q.x, q.y), way.x, way.y, a, b])


## The faces of a border's wall: three points each, seen from whichever side is lower. [points, the way it looks]
static func faces(b: PackedFloat32Array, k: int) -> Array:
	var p := Vector2(b[k], b[k + 1])
	var q := Vector2(b[k + 2], b[k + 3])
	var dp := b[k + 4] - b[k + 6]
	var dq := b[k + 5] - b[k + 7]
	if maxf(absf(dp), absf(dq)) < 0.004:
		return []
	var to_b := Vector3(b[k + 8], 0, b[k + 9])
	var ap := Vector3(p.x, b[k + 4], p.y)
	var aq := Vector3(q.x, b[k + 5], q.y)
	var bp := Vector3(p.x, b[k + 6], p.y)
	var bq := Vector3(q.x, b[k + 7], q.y)
	if dp * dq >= 0.0:
		return [[[ap, aq, bq, ap, bq, bp], to_b if dp + dq > 0.0 else -to_b]]
	var f := dp / (dp - dq) # where they pass one another
	var m := ap.lerp(aq, f)
	return [[[ap, m, bp], to_b if dp > 0.0 else -to_b], [[m, aq, bq], to_b if dq > 0.0 else -to_b]]


## Every wall of the land, to be struck. (ConcavePolygonShape3D takes it from either side.) `least`: only where it is that
## high, for those who walk by the height of the ground and are lifted over anything lower: a kerb would hold them.
static func wall_faces(t: Terrain, least := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in range(0, t.borders.size(), FLOATS):
		var one := t.borders.slice(k, k + FLOATS)
		if least > 0.0:
			var dp := absf(one[4] - one[6])
			var dq := absf(one[5] - one[7])
			if maxf(dp, dq) < least:
				continue
			if minf(dp, dq) < least and (one[4] - one[6]) * (one[5] - one[7]) >= 0.0: # from where it is high enough
				var f := (least - dp) / (dq - dp)
				var end := 0 if dp < least else 1
				one[end * 2] = lerpf(t.borders[k], t.borders[k + 2], f)
				one[end * 2 + 1] = lerpf(t.borders[k + 1], t.borders[k + 3], f)
				one[4 + end] = lerpf(t.borders[k + 4], t.borders[k + 5], f)
				one[6 + end] = lerpf(t.borders[k + 6], t.borders[k + 7], f)
		for f: Array in faces(one, 0):
			for v: Vector3 in f[0]:
				out.append(v)
	return out


## All the ground, as it is drawn: whole squares, and the pieces of those that are cut.
static func ground_faces(t: Terrain) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := t.vertices_per_side
	var half := float(t.half_extent)
	for j in n - 1:
		for i in n - 1:
			var k := j * n + i
			if t.mixed[k]:
				out.append_array(t.pieces[k])
				continue
			if t.walk[k] < Terrain.VOID_Y + 1.0:
				continue
			var x := i * Terrain.CELL - half
			var z := j * Terrain.CELL - half
			var a := Vector3(x, t.walk[k], z)
			var b := Vector3(x + Terrain.CELL, t.walk[k + 1], z)
			var c := Vector3(x, t.walk[k + n], z + Terrain.CELL)
			var d := Vector3(x + Terrain.CELL, t.walk[k + n + 1], z + Terrain.CELL)
			out.append_array([a, b, c, b, d, c])
	return out


## The square metres no walker goes through: those a wall runs across, and the void. 1 where it is open.
static func open_cells(t: Terrain) -> PackedByteArray:
	var side := t.half_extent * 2
	var out := PackedByteArray()
	out.resize(side * side)
	var n := t.vertices_per_side
	for z in side:
		for x in side:
			out[z * side + x] = int(t.walk[int(z / Terrain.CELL) * n + int(x / Terrain.CELL)] > Terrain.VOID_Y + 1.0)
	for k in range(0, t.borders.size(), FLOATS):
		var dp := absf(t.borders[k + 4] - t.borders[k + 6])
		var dq := absf(t.borders[k + 5] - t.borders[k + 7])
		if maxf(dp, dq) < PLANNED:
			continue
		var p := Vector2(t.borders[k], t.borders[k + 1])
		var q := Vector2(t.borders[k + 2], t.borders[k + 3])
		var many := maxi(1, ceili(p.distance_to(q) / 0.12))
		for s in many + 1:
			var f := float(s) / many
			if lerpf(dp, dq, f) < PLANNED:
				continue
			var at := p.lerp(q, f) + Vector2.ONE * float(t.half_extent)
			var x := clampi(int(at.x), 0, side - 1)
			var z := clampi(int(at.y), 0, side - 1)
			out[z * side + x] = 0
	return out
