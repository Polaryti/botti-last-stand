class_name PathGrid
extends RefCounted
## 1 m walkability grid. Every solid box marks the cells it touches, so the grid can
## never disagree with collision. Each zombie asks for its own path when it needs one.

var size: int
var half: float
var astar := AStarGrid2D.new()
var crops: PackedByteArray
var _far := AStarGrid2D.new() # 4 m cells, for planning long journeys cheaply

## Plan every way in full on the fine grid. On the coastal maps a sea wall or a breakwater is a line
## one cell thick between two levels, which the coarse grid cannot see: it would send walkers straight
## at the wall and never round by the stairs.
var fine_only := false
var closed_steep := 0 # cells block_steep shut

const FAR_CELL := 4
const LONG_TRIP := 44.0
const LEG := 32.0


## Says whether shut gates stand between two points (Fort.sealed), where a map has any.
var sealed := Callable()


func _init(world_size: int) -> void:
	size = world_size
	half = world_size * 0.5
	astar.region = Rect2i(0, 0, size, size)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.jumping_enabled = false # (jump search is 3 to 10 times slower on land with this many corners: LL-086)
	astar.update()
	crops.resize(size * size)


func to_cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x + half)), 0, size - 1), clampi(int(floor(p.z + half)), 0, size - 1))


func to_world(c: Vector2i) -> Vector3:
	return Vector3(c.x + 0.5 - half, 0.0, c.y + 0.5 - half)


func block_box(centre: Vector3, box: Vector3) -> void:
	var a := to_cell(centre - box * 0.5 + Vector3(0.02, 0, 0.02))
	var b := to_cell(centre + box * 0.5 - Vector3(0.02, 0, 0.02))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			astar.set_point_solid(Vector2i(x, y), true)


## A box that is not lined up with the grid. A cell closes if its middle is in the box or very near it
## (or, with solid false, opens again: a door that has gone).
func block_turned(t: Transform3D, box: Vector3, solid := true) -> void:
	var half_x := box.x * 0.5 + 0.35
	var half_z := box.z * 0.5 + 0.35
	var reach := Vector2(half_x, half_z).length()
	var a := to_cell(t.origin - Vector3(reach, 0, reach))
	var b := to_cell(t.origin + Vector3(reach, 0, reach))
	var inv := t.basis.inverse()
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var local := inv * (to_world(Vector2i(x, y)) - Vector3(t.origin.x, 0.0, t.origin.z))
			if absf(local.x) < half_x and absf(local.z) < half_z:
				astar.set_point_solid(Vector2i(x, y), solid)


## Lower than this beside a deck, the land is a drop off it: more than anyone can step back up.
const DECK_DROP := 0.5
## How far before each end of a deck the ground has to be level with it.
const APPROACH := 3.0
## How far inside a deck's edge a way across it keeps: about a body's width.
const KEEP_IN := 0.35


## Beside a bridge over a drop: the land is laid level with the deck a little wider than its planks, so
## that nothing standing by it reads the bottom of the drop (Terrain._lay_deck), but anyone who walks
## there falls. Closed wherever the land itself lies far below the deck, so a way across keeps to the
## planks. Over Fontanova's Ravine those cells are the chasm and already closed; over Selvaria's gorge
## they are not.
func block_off_decks(t: Terrain) -> int:
	if not t.ledge_bridges():
		return 0
	var closed := 0
	for b: Dictionary in t.bridges():
		var bounds := Rect2(b["bounds"])
		var lo := to_cell(Vector3(bounds.position.x, 0, bounds.position.y))
		var hi := to_cell(Vector3(bounds.end.x, 0, bounds.end.y))
		var a: Vector2 = b["a"]
		var along: Vector2 = b["along"]
		var across: Vector2 = b["across"]
		var length: float = b["length"]
		var half: float = b["half"]
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var middle := to_world(Vector2i(x, y))
				var at := Vector2(middle.x, middle.z) - a
				var run := at.dot(along)
				var side := absf(at.dot(across))
				# Its sides, and the ground just before each end: a way onto a deck has to arrive level with it.
				# A way along it keeps to its middle: one at the planks' edge walks a body off them.
				if run < -APPROACH or run > length + APPROACH or (run >= 0.0 and run <= length and side < half - KEEP_IN):
					continue
				# The lowest ground anywhere under the cell, not just at its middle: a body standing there
				# is wider than a point, and a bank falls away within a metre.
				var low := t.ground_height(middle.x, middle.z)
				for o: Vector2 in [Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
					low = minf(low, t.ground_height(middle.x + o.x, middle.z + o.y))
				if low < t.deck_y(b, clampf(run / length, 0.0, 1.0)) - DECK_DROP and not astar.is_point_solid(Vector2i(x, y)):
					astar.set_point_solid(Vector2i(x, y), true)
					closed += 1
	return closed


## Ground too steep to walk up (rising more than `rise` metres a metre between neighbouring points of
## the land): closed, so nothing plans a way up a sea wall's slope or a breakwater's tumbled side it
## could never climb, and goes round by the stairs instead. On the coastal maps (Port Vael, the
## Lantern Road), where the sea meets stone.
## The Ravine's floor, far below the rims: no one should be led down into it (only bridges cross it).
func block_chasms(t: Terrain) -> int:
	if t.chasms.is_empty():
		return 0
	var closed := 0
	for y in size:
		for x in size:
			var middle := to_world(Vector2i(x, y))
			if t.in_chasm(middle.x, middle.z) and not t.on_deck(middle.x, middle.z) and t.ground_height(middle.x, middle.z) < Terrain.CHASM_DEATH:
				if not astar.is_point_solid(Vector2i(x, y)):
					astar.set_point_solid(Vector2i(x, y), true)
					closed += 1
	return closed


func block_steep(t: Terrain, rise: float) -> int:
	var n := t.vertices_per_side
	var limit := rise * Terrain.CELL
	var closed := 0
	for j in n - 1:
		for i in n - 1:
			var a := t.walk[j * n + i]
			var b := t.walk[j * n + i + 1]
			var c := t.walk[(j + 1) * n + i]
			var d := t.walk[(j + 1) * n + i + 1]
			if maxf(maxf(absf(a - b), absf(c - d)), maxf(absf(a - c), absf(b - d))) <= limit:
				continue
			var x0 := i * Terrain.CELL - t.half_extent
			var z0 := j * Terrain.CELL - t.half_extent
			var lo := to_cell(Vector3(x0 + 0.05, 0, z0 + 0.05))
			var hi := to_cell(Vector3(x0 + Terrain.CELL - 0.05, 0, z0 + Terrain.CELL - 0.05))
			for y in range(lo.y, hi.y + 1):
				for x in range(lo.x, hi.x + 1):
					var middle := to_world(Vector2i(x, y))
					if t.on_deck(middle.x, middle.z):
						continue # a bridge's deck spans it: walked over, not climbed (Fontanova's rope bridges)
					if not astar.is_point_solid(Vector2i(x, y)):
						astar.set_point_solid(Vector2i(x, y), true)
						closed += 1
	closed_steep += closed
	return closed


## A gate opening or closing.
func set_box(centre: Vector3, box: Vector3, solid: bool) -> void:
	var a := to_cell(centre - box * 0.5 + Vector3(0.02, 0, 0.02))
	var b := to_cell(centre + box * 0.5 - Vector3(0.02, 0, 0.02))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			astar.set_point_solid(Vector2i(x, y), solid)


func mark_crops(x0: float, z0: float, x1: float, z1: float) -> void:
	var a := to_cell(Vector3(x0, 0, z0))
	var b := to_cell(Vector3(x1, 0, z1))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			crops[y * size + x] = 1


func mark_crops_turned(t: Transform3D, field: Vector2) -> void:
	var half := field * 0.5 - Vector2(0.5, 0.5)
	var reach := half.length() + 1.0
	var a := to_cell(t.origin - Vector3(reach, 0, reach))
	var b := to_cell(t.origin + Vector3(reach, 0, reach))
	var inv := t.basis.inverse()
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var local := inv * (to_world(Vector2i(x, y)) - Vector3(t.origin.x, 0.0, t.origin.z))
			if absf(local.x) < half.x and absf(local.z) < half.y:
				crops[y * size + x] = 1


func in_crops(p: Vector3) -> bool:
	var c := to_cell(p)
	return crops[c.y * size + c.x] == 1


func is_free(c: Vector2i) -> bool:
	return astar.is_in_boundsv(c) and not astar.is_point_solid(c)


## Can something walk this straight line? The two ends' own cells do not count: someone standing
## against a wall is in a cell the wall touches, and they can still be walked up to.
func line_is_open(from: Vector3, to: Vector3) -> bool:
	var a := to_cell(from)
	var b := to_cell(to)
	var steps := int(Vector2(to.x - from.x, to.z - from.z).length() / 0.4)
	for i in range(1, steps):
		var c := to_cell(from.lerp(to, float(i) / steps))
		if c != a and c != b and astar.is_point_solid(c):
			return false
	return true


func nearest_free(c: Vector2i) -> Vector2i:
	if is_free(c):
		return c
	for r in range(1, 12):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if is_free(n):
					return n
	return c


## Called when the map is finished. A coarse cell is open unless most of it is blocked, so walls
## do not close it, and only what really divides the map does: the river, the cliffs, the forest.
func build_far_grid() -> void:
	var n := ceili(float(size) / FAR_CELL)
	_far.region = Rect2i(0, 0, n, n)
	_far.cell_size = Vector2.ONE
	_far.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_far.jumping_enabled = false
	_far.update()
	for y in n:
		for x in n:
			var open := 0
			for dy in FAR_CELL:
				for dx in FAR_CELL:
					if is_free(Vector2i(x * FAR_CELL + dx, y * FAR_CELL + dy)):
						open += 1
			var cells := mini(FAR_CELL, size - x * FAR_CELL) * mini(FAR_CELL, size - y * FAR_CELL)
			_far.set_point_solid(Vector2i(x, y), open * 16 < cells * 6)


## The way to somewhere. Far away, this only plans the next stretch: the walker asks again when it
## gets there. A full path across this map costs as much as the rest of the frame put together.
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	if fine_only or Vector2(from.x - to.x, from.z - to.z).length() <= LONG_TRIP:
		return path(from, to)
	var a := _far_nearest(from)
	var b := _far_nearest(to)
	var travelled := 0.0
	var last := Vector2(from.x, from.z)
	var stop := Vector3(to)
	for c: Vector2i in _far.get_id_path(a, b, true):
		var p := Vector2((c.x + 0.5) * FAR_CELL - half, (c.y + 0.5) * FAR_CELL - half)
		var step := last.distance_to(p)
		if travelled + step > LEG and travelled > 0.0:
			break
		travelled += step
		last = p
		stop = Vector3(p.x, 0.0, p.y)
		if travelled > LEG * 0.6:
			break
	return path(from, stop)


func _far_nearest(p: Vector3) -> Vector2i:
	var n := _far.region.size.x
	var c := Vector2i(clampi(int((p.x + half) / FAR_CELL), 0, n - 1), clampi(int((p.z + half) / FAR_CELL), 0, n - 1))
	if not _far.is_point_solid(c):
		return c
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if _far.is_in_boundsv(q) and not _far.is_point_solid(q):
					return q
	return c


## Where a walker with no way in ends up: the open ground nearest what it wants, on its own side of the
## walls. A search that cannot succeed looks at every cell of the map before it gives up (LL-083).
func _stop_short(from: Vector3, to: Vector3) -> Vector3:
	var span := Vector3(from.x - to.x, 0.0, from.z - to.z)
	var steps := ceili(span.length() / 0.5)
	for i in steps:
		var at := to + span * (float(i) / steps)
		if is_free(to_cell(at)) and not sealed.call(from, at):
			return at
	return from


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	if sealed.is_valid() and sealed.call(from, to):
		to = _stop_short(from, to)
	var a := nearest_free(to_cell(from))
	var b := nearest_free(to_cell(to))
	if a == b or not is_free(a) or not is_free(b):
		return out
	# Only where it turns: a straight run is one leg, however many cells it crosses.
	var cells := astar.get_id_path(a, b, true)
	for i in cells.size():
		if i == 0 or i == cells.size() - 1 or cells[i] - cells[i - 1] != cells[i + 1] - cells[i]:
			out.append(to_world(cells[i]))
	return out


## Cells reachable from one point. Used by tests and to reject sealed-off spawn spots.
func flood(from: Vector3) -> Dictionary:
	var seen := {}
	var start := nearest_free(to_cell(from))
	if not is_free(start):
		return seen
	var stack: Array[Vector2i] = [start]
	seen[start] = true
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if is_free(n) and not seen.has(n):
				seen[n] = true
				stack.append(n)
	return seen


## Every cell that can be walked to from any of these points: a byte a cell, row by row, 1 where it
## can. `open` may refuse a cell the grid itself calls free (too steep, too near the edge).
func reach_from(starts: Array[Vector3], open: Callable) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(size * size)
	var stack: Array[Vector2i] = []
	for from: Vector3 in starts:
		var c := nearest_free(to_cell(from))
		if is_free(c) and seen[c.y * size + c.x] == 0:
			seen[c.y * size + c.x] = 1
			stack.append(c)
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if not astar.is_in_boundsv(n) or seen[n.y * size + n.x] != 0:
				continue
			if astar.is_point_solid(n) or not open.call(n):
				seen[n.y * size + n.x] = 2 # looked at, and closed
				continue
			seen[n.y * size + n.x] = 1
			stack.append(n)
	for i in seen.size():
		if seen[i] == 2:
			seen[i] = 0
	return seen


## Ground that can be crossed but should not be: every way through this circle costs `weight` times
## its length from now on, so whatever plans a way goes round it when there is a way round.
func weigh_disc(centre: Vector3, radius: float, weight: float) -> void:
	var c := to_cell(centre)
	var r := ceili(radius)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var n := c + Vector2i(dx, dy)
			if astar.is_in_boundsv(n) and Vector2(dx, dy).length() <= radius and not astar.is_point_solid(n):
				astar.set_point_weight_scale(n, weight)
	var far_r := ceili(radius / FAR_CELL)
	var fc := Vector2i(c.x / FAR_CELL, c.y / FAR_CELL)
	for dy in range(-far_r, far_r + 1):
		for dx in range(-far_r, far_r + 1):
			var n := fc + Vector2i(dx, dy)
			if _far.is_in_boundsv(n) and Vector2(dx, dy).length() * FAR_CELL <= radius and not _far.is_point_solid(n):
				_far.set_point_weight_scale(n, weight)
