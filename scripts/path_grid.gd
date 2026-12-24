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


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		close()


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
			shut(Vector2i(x, y), true)
	_mend_mid(a, b)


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
				shut(Vector2i(x, y), solid)
	_mend_mid(a, b)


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
					shut(Vector2i(x, y), true)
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
					shut(Vector2i(x, y), true)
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
						shut(Vector2i(x, y), true)
						closed += 1
	closed_steep += closed
	return closed


## A gate opening or closing.
func set_box(centre: Vector3, box: Vector3, solid: bool) -> void:
	var a := to_cell(centre - box * 0.5 + Vector3(0.02, 0, 0.02))
	var b := to_cell(centre + box * 0.5 - Vector3(0.02, 0, 0.02))
	hold()
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			shut(Vector2i(x, y), solid)
	_mend_mid(a, b)
	let_go()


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
	return path(from, _next_leg(from, to))


func _next_leg(from: Vector3, to: Vector3) -> Vector3:
	if fine_only or Vector2(from.x - to.x, from.z - to.z).length() <= LONG_TRIP:
		return to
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
	return stop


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
	to = _open_side(from, to)
	hold()
	var way := _search(from, to)
	let_go()
	return way


func _open_side(from: Vector3, to: Vector3) -> Vector3:
	return _stop_short(from, to) if sealed.is_valid() and sealed.call(from, to) else to


# --- Ways worked out beside the game ---------------------------------------------------------------
# A way across Campanara takes 3 to 12 ms and the first after a gate has shut 25 (know_parts), all of it on one frame:
# the stops Mario felt where the fight was thick (LL-131). Whoever walks asks here instead, goes on with what it has,
# and is told a frame or two later, on the game's own thread. One search at a time, in the order they were asked.

static var at_once := DisplayServer.get_name() == "headless" # tests and simulated nights run faster than the clock: answered on the spot

var _wanted := false # the game's own thread is waiting for the ground
const ASK_EVERY := 0.3 # seconds: whoever finds no way does not ask again sooner

var _ground := Mutex.new() # held while the squares are searched or changed
var _desk := Mutex.new() # held to put down or take up a question or an answer
var _asked: Array[Array] = [] # [from, to, who to tell]
var _answers: Array[Array] = [] # [who to tell, the way]
var _busy := false
var _task := -1


## The way to somewhere, given to `then` when it is known: the next stretch of it (route), or all of it (`whole`).
func ask(from: Vector3, to: Vector3, whole: bool, then: Callable) -> void:
	if at_once:
		then.call(path(from, to) if whole else route(from, to))
		return
	to = _open_side(from, to if whole else _next_leg(from, to))
	_desk.lock()
	_asked.append([from, to, then])
	var idle := not _busy
	_busy = true
	_desk.unlock()
	if idle:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
		_task = WorkerThreadPool.add_task(_answer_all, true, "ways")


## The ground kept from the searching thread, for the game's own to search or to change. (They may be nested: a change
## of many squares holds it once round them all.)
func hold() -> void:
	_wanted = true
	_ground.lock()
	_wanted = false


func let_go() -> void:
	_ground.unlock()


func _answer_all() -> void:
	while true:
		_desk.lock()
		if _asked.is_empty():
			_busy = false
			_desk.unlock()
			return
		var q: Array = _asked.pop_front()
		_desk.unlock()
		while _wanted: # (the game goes first)
			OS.delay_usec(20)
		_ground.lock()
		var way := _search(q[0], q[1])
		_ground.unlock()
		_desk.lock()
		_answers.append([q[2], way])
		_desk.unlock()


## Tells whoever asked. World calls it at the start of every step.
func deliver() -> void:
	if _task < 0:
		return
	_desk.lock()
	var ready := _answers
	_answers = []
	_desk.unlock()
	for a: Array in ready:
		if (a[0] as Callable).is_valid():
			(a[0] as Callable).call(a[1])


## Before the world goes: nothing is left searching a land that is being freed.
func close() -> void:
	_desk.lock()
	_asked.clear()
	_desk.unlock()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_answers.clear()


func _search(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a := nearest_free(to_cell(from))
	var b := nearest_free(to_cell(to))
	if a == b or not is_free(a) or not is_free(b):
		return out
	if _parts_known and _part[a.y * size + a.x] != _part[b.y * size + b.x]:
		b = _nearest_in_part(_part[a.y * size + a.x], b, a)
		if b == a:
			return out
	if _mid and Vector2(a - b).length() > MID_TRIP:
		var far := _long_way(a, b)
		if not far.is_empty():
			return far
	var cells := astar.get_id_path(a, b, true)
	if not _parts_known and (cells.is_empty() or cells[-1] != b):
		know_parts() # (no way there: so that the next who asks need not look over the whole land to find it out)
	return _cells_out(cells)


# --- Ground with no way to it ----------------------------------------------------------------------
# A search that cannot arrive looks at every cell there is before it gives up: 16 ms on Campanara, and an enemy asks
# again twice a second for as long as its goal is out of reach (LL-124; LL-083 was the same at the Fort's gates). The
# first that fails has the land parted into what hangs together; from then on a goal in another part is taken for the
# nearest ground in one's own.
var _part := PackedInt32Array()
var _parts_known := false
var _ends := {} # [part, about where] -> the nearest one gets
const PART_REACH := 48 # cells


## Shuts a cell or opens it, for good or until the next change. Everything that does so goes through here.
func shut(c: Vector2i, on: bool) -> void:
	if astar.is_point_solid(c) != on:
		hold()
		astar.set_point_solid(c, on)
		_parts_known = false
		let_go()


## Said once the map is whole, and again after a change the first time a search fails.
func know_parts() -> void:
	if _parts_known:
		return
	_part.resize(size * size)
	_part.fill(-1)
	var parent := PackedInt32Array() # of each run of open cells in a row, the run it is joined to
	var above: Array[Vector3i] = [] # the runs of the row before: first cell, last, number
	for y in size:
		var runs: Array[Vector3i] = []
		var x := 0
		while x < size:
			if astar.is_point_solid(Vector2i(x, y)):
				x += 1
				continue
			var from := x
			while x < size and not astar.is_point_solid(Vector2i(x, y)):
				x += 1
			var number := parent.size()
			parent.append(number)
			runs.append(Vector3i(from, x - 1, number))
			for i in range(from, x):
				_part[y * size + i] = number
		var k := 0
		for run in runs:
			while k < above.size() and above[k].y < run.x:
				k += 1
			var j := k
			while j < above.size() and above[j].x <= run.y:
				var a := _root_of(parent, run.z)
				var b := _root_of(parent, above[j].z)
				if a != b:
					parent[maxi(a, b)] = mini(a, b)
				j += 1
		above = runs
	for i in parent.size():
		parent[i] = _root_of(parent, i)
	for i in _part.size():
		if _part[i] >= 0:
			_part[i] = parent[_part[i]]
	_ends.clear()
	_parts_known = true


static func _root_of(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		i = parent[i]
	return i


func _nearest_in_part(part: int, to: Vector2i, from: Vector2i) -> Vector2i:
	for r in range(1, PART_REACH):
		var best := Vector2i(-1, -1)
		var best_d := INF
		for k in range(-r, r + 1):
			for c: Vector2i in [to + Vector2i(k, -r), to + Vector2i(k, r), to + Vector2i(-r, k), to + Vector2i(r, k)]:
				if c.x >= 0 and c.y >= 0 and c.x < size and c.y < size and _part[c.y * size + c.x] == part:
					var d := Vector2(c - to).length_squared()
					if d < best_d:
						best_d = d
						best = c
		if best.x >= 0:
			return best
	# Further off than that: looked for once, and remembered while the land stays as it is.
	var key := Vector3i(part, to.x / 6, to.y / 6)
	if not _ends.has(key):
		var cells := astar.get_id_path(from, to, true)
		_ends[key] = cells[-1] if not cells.is_empty() else from
	return _ends[key]


## Only where it turns: a straight run is one leg, however many cells it crosses.
func _cells_out(cells: Array[Vector2i]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in cells.size():
		if i == 0 or i == cells.size() - 1 or cells[i] - cells[i - 1] != cells[i + 1] - cells[i]:
			out.append(to_world(cells[i]))
	return out


# --- Long ways on the big islands ------------------------------------------------------------------
# On the coastal maps every way is planned on the fine grid (`fine_only`), and on a big one a long way round looked at
# tens of thousands of cells: 5 to 11 ms on one frame, and three times that on a phone (LL-124). So those are first
# looked for on squares of 2 m, each open only if all four of its cells are: no wall can fall between two of them.
const MID_TRIP := 30.0
var _mid: AStarGrid2D


## `decks`: bridges too narrow for a square of open ground (Selvaria's fallen tree, 2.2 m): theirs are opened along
## the middle of the planks, and each keeps the very cell to walk by.
var _mid_spot := {} # square -> cell

func build_mid_grid(decks: Array = []) -> void:
	var n := size / 2
	_mid = AStarGrid2D.new()
	_mid.region = Rect2i(0, 0, n, n)
	_mid.cell_size = Vector2.ONE
	_mid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_mid.update()
	_mend_mid(Vector2i.ZERO, Vector2i(size - 1, size - 1))
	for d: Dictionary in decks:
		if float(d["half"]) >= 2.0:
			continue
		var length: float = d["length"]
		var before := Vector2i(-1, -1)
		var run := -1.0
		while run <= length + 1.0:
			var at: Vector2 = (d["a"] as Vector2) + (d["along"] as Vector2) * run
			var c := to_cell(Vector3(at.x, 0, at.y))
			run += 0.5
			if not is_free(c) or c / 2 == before:
				continue
			var m := c / 2
			if before.x >= 0 and m.x != before.x and m.y != before.y:
				_deck_square(Vector2i(m.x, before.y), c) # (squares join by their sides here, not across a corner)
			_deck_square(m, c)
			before = m


## The squares over these cells looked at again: a door shut or opened, a storm that settled.
func _mend_mid(from: Vector2i, to: Vector2i) -> void:
	if _mid == null:
		return
	hold()
	for y in range(maxi(0, from.y / 2), mini(size / 2 - 1, to.y / 2) + 1):
		for x in range(maxi(0, from.x / 2), mini(size / 2 - 1, to.x / 2) + 1):
			var c := Vector2i(x * 2, y * 2)
			var shut := astar.is_point_solid(c) or astar.is_point_solid(c + Vector2i.RIGHT) or astar.is_point_solid(c + Vector2i.DOWN) or astar.is_point_solid(c + Vector2i.ONE)
			if _mid_spot.has(Vector2i(x, y)):
				shut = astar.is_point_solid(_mid_spot[Vector2i(x, y)])
			_mid.set_point_solid(Vector2i(x, y), shut)
			if not shut:
				_mid.set_point_weight_scale(Vector2i(x, y), astar.get_point_weight_scale(c))
	let_go()


func _deck_square(m: Vector2i, c: Vector2i) -> void:
	if _mid.is_in_boundsv(m) and _mid.is_point_solid(m):
		_mid.set_point_solid(m, false)
		_mid_spot[m] = c


## The cell a square of the long way is walked by.
func _spot(m: Vector2i) -> Vector2i:
	return _mid_spot.get(m, m * 2)


func _mid_nearest(c: Vector2i) -> Vector2i:
	var m := c / 2
	var any := Vector2i(-1, -1)
	for r in 5:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := m + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and _mid.is_in_boundsv(q) and not _mid.is_point_solid(q):
					if r == 0 or line_is_open(to_world(c), to_world(_spot(q))):
						return q
					if any.x < 0:
						any = q # (one beyond a wall, if there is no other)
	return any


## The long way from one cell to another by the 2 m squares, its two ends worked out finely; nothing if there is none.
func _long_way(a: Vector2i, b: Vector2i) -> PackedVector3Array:
	var out := PackedVector3Array()
	var from := _mid_nearest(a)
	var to := _mid_nearest(b)
	if from.x < 0 or to.x < 0 or from == to:
		return out
	var squares := _mid.get_id_path(from, to)
	if squares.size() < 8:
		return out
	var first := _spot(squares[2])
	var last := _spot(squares[-3])
	var start := astar.get_id_path(a, first)
	var end := astar.get_id_path(last, b)
	if start.is_empty() or end.is_empty() or start.size() > 48 or end.size() > 48:
		return out # (what is a step off on the squares is a long way round on foot: leave it to the fine grid)
	out.append_array(_cells_out(start))
	for i in range(3, squares.size() - 3):
		if squares[i] - squares[i - 1] != squares[i + 1] - squares[i] or _mid_spot.has(squares[i]) or _mid_spot.has(squares[i - 1]) or _mid_spot.has(squares[i + 1]):
			out.append(to_world(_spot(squares[i])))
	out.append_array(_cells_out(end))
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
	hold()
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var n := c + Vector2i(dx, dy)
			if astar.is_in_boundsv(n) and Vector2(dx, dy).length() <= radius and not astar.is_point_solid(n):
				astar.set_point_weight_scale(n, weight)
	let_go()
	_mend_mid(c - Vector2i(r, r), c + Vector2i(r, r))
	var far_r := ceili(radius / FAR_CELL)
	var fc := Vector2i(c.x / FAR_CELL, c.y / FAR_CELL)
	for dy in range(-far_r, far_r + 1):
		for dx in range(-far_r, far_r + 1):
			var n := fc + Vector2i(dx, dy)
			if _far.is_in_boundsv(n) and Vector2(dx, dy).length() * FAR_CELL <= radius and not _far.is_point_solid(n):
				_far.set_point_weight_scale(n, weight)
