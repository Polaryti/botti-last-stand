@tool
class_name Terrain
extends RefCounted
## The ground: one height function that the mesh, the player's collision, zombies, items and
## pathing all share. walk is what you stand on, including bridge decks. visual is what is
## drawn, so the river bed stays visible under a bridge.

static var HALF := 110
const CELL := 2.0
const DECK_FLAT := 2.6
static var SIZE := 111 # vertices per side
const WATER_Y := -0.7
const VOID_Y := -40.0
const ISLAND_RIM := 2.0
const BED_Y := -1.25 # shallow enough for anyone to wade across
const LAYER := 16 # the ground: blocks the player, sight and shots
const BARRIER := 32 # the river and the cliffs: block bodies, but not sight or shots
const ENEMY_ONLY := 128 # blocks enemies and nothing else
const WINDOW := 8 # a window's opening: seen and shot through, never climbed through or struck through
const STEEP := 0.86 # height per metre: steeper than about 40 degrees cannot be walked
const BANK := 5.0
const WADE := 0.6 # how deep the water can be before it stops you
const CURRENT := 1.7 # metres a second the river carries you
const STREAM_CURRENT := 0.6 # and Selvaria's stream

var islands: Array[Vector4] = [] # x, z, radius and height. With any at all, the rest of the map is empty sky.
var floating := false # Astravale: the islands hang in the air, rounded to their rims (no wall of rock down to the void)
var ramps: Array = [] # the Mists' ways up from a shelf to its island (MapIslands.RAMPS)
var _island_wobble: Array[float] = []
var _island_rough: Array[float] = []
var _terraces: Array[Dictionary] = []
var river: Array[Vector2] = [] # flows from the first point to the last
var river_width := 4.2
var roughness := 5.5
var calm_radius := 30.0
var walk := PackedFloat32Array()
var visual := PackedFloat32Array()
## A land drawn wholly by its own rule (Gelmar, Alhora): its height, given the noise there; how it looks from
## above where that is not its height (under the sea's ice); and its colour.
var shape := Callable() # (x, z, noise -1..1) -> height
var seen := Callable() # (x, z, height) -> the height it is drawn at
var paint := Callable() # (x, z, height, fine 0..1, broad 0..1, steep) -> Color
## A land of levels (Endins, LandCut): which of its surfaces a place lies on, and how high that surface is there. Then
## the squares a border crosses are cut along it, and between two heights stands a wall.
var tier := Callable() # (x, z) -> which surface, or -1 where there is nothing
var tier_height := Callable() # (surface, x, z) -> its height
var mixed := PackedByteArray() # the squares that are cut
var pieces := {} # such a square -> the ground in it, in triangles
var borders := PackedFloat32Array() # and what runs between two surfaces (LandCut.FLOATS each)
var known_cut := {} # as an earlier day worked it out (MapStore)
var tones := PackedColorArray() # the ground's colour at each vertex drawn so far (patch_mesh)
var _noise := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _hills: Array[Vector4] = []
var _pads: Array[Dictionary] = [] # levelled at a height given by the map
var _auto_pads: Array[Dictionary] = [] # levelled at whatever height the land has there
var _cuts: Array[Dictionary] = []
var _bridges: Array[Dictionary] = []
var _hung: Array[Dictionary] = [] # those of them that hang free (suspended_deck_y): most maps have none
var bake_revision := 0
var known_shape := PackedFloat32Array() # the land as an earlier day worked it out (MapStore), for bake()
var _fords: Array[Dictionary] = []


## A shore (Port Vael), or empty: from the harbour wall at z = "z" the land falls to tidal flats,
## sloping from "top" down to "low" at z = "end", beyond which the open sea is deep (SEA_Y). The bay is
## "half" metres either side of x = 0; past it the headlands keep their own ground until the sea.
var coast := {}
const SEA_Y := -3.6
const SEA_DEEP := -2.2 # past the flats and deeper than this: the open sea, which no one walks into
var _pools: Array[Vector3] = []
var _streams: Array = []
var _pool_tops: Array[Vector3] = [] # (water height, reach) of each of _pools
## An island (Fontanova), or empty: land out to a wobbling shore "r" metres from the middle, then a
## shelf going down into the open sea, which stays deep (ISLE_FLOOR) out to the horizon. Low land
## meets the sea in long beaches; high land drops into it as cliffs. Wading in is allowed, but out
## past ISLE_DROWN deep you drown (Player).
var isle := {}
const ISLE_SEA_Y := -0.2 # the water's level all round the island
const ISLE_FLOOR := -7.0 # the open sea's floor
const ISLE_SHELF := 34.0 # metres from the shore to the deep floor
const ISLE_LAND := 1.6 # the lowest the land inside the shore is allowed to lie
const ISLE_DROWN := 1.5 # water deeper than this closes over your head


var half_extent := HALF
var vertices_per_side := SIZE


func _init() -> void:
	_noise.seed = 71
	_noise.frequency = 0.011
	_noise.fractal_octaves = 3
	_detail.seed = 13
	_detail.frequency = 0.05
	_detail.fractal_octaves = 1
	walk.resize(vertices_per_side * vertices_per_side)
	visual.resize(vertices_per_side * vertices_per_side)


## How big the land is, from the centre to its edge. Set before making a Terrain for a map.
static func use_half(half: int) -> void:
	HALF = half
	SIZE = int(half * 2.0 / CELL) + 1


func add_island(island: Vector4, wobble: float, rough := 0.5) -> void:
	islands.append(island)
	_island_wobble.append(wobble)
	_island_rough.append(rough)


## A bowl: flat at y0 inside r0, rising to y1 at r1.
func terrace(c: Vector2, r0: float, r1: float, y0: float, y1: float) -> void:
	_terraces.append({"c": c, "r0": r0, "r1": r1, "y0": y0, "y1": y1})


## The land of the islands: the top of whichever is highest here, then the edge, then a long way down.
## Stairs and bowls belong to every island they cross, so that a stair going over an island's edge onto
## a lower shelf carries on as one slope.
func _island_shape(x: float, z: float) -> float:
	var best := VOID_Y
	for i in islands.size():
		var g := islands[i]
		var edge := island_edge(i, atan2(z - g.y, x - g.x))
		var past := Vector2(x - g.x, z - g.y).length() - edge
		if past >= ISLAND_RIM:
			continue
		var uneven := (_detail.get_noise_2d(x, z) * 0.5 + _noise.get_noise_2d(x * 2.0, z * 2.0)) * _island_rough[i] * clampf(-past / 6.0, 0.0, 1.0)
		var top := g.w + (uneven * AstraLand.off_the_ways(i, Vector2(x - g.x, z - g.y), 8.0) if floating else uneven)
		if floating:
			top += AstraLand.relief(i, x, z, _noise.get_noise_2d(x * 1.7 + 40.0, z * 1.7), _detail.get_noise_2d(x * 1.4, z * 1.4))
		for t: Dictionary in _terraces:
			var d := Vector2(x, z).distance_to(t["c"])
			if d < float(t["r1"]):
				top = lerpf(float(t["y0"]), float(t["y1"]), clampf((d - float(t["r0"])) / (float(t["r1"]) - float(t["r0"])), 0.0, 1.0))
		for c: Dictionary in _cuts:
			top = _apply_cut(c, x, z, top)
		best = maxf(best, lerpf(top, VOID_Y, smoothstep(-0.5, ISLAND_RIM, past)))
	# A shelf ramp remains solid even where it crosses the gap between island rims.
	for ramp: Array in ramps:
		var a: Vector3 = ramp[0]
		var b: Vector3 = ramp[1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var t := clampf(Vector2(x - a.x, z - a.z).dot(ab) / ab.length_squared(), 0, 1)
		var distance := Vector2(x, z).distance_to(Vector2(a.x, a.z) + ab * t)
		if distance < 8.0:
			var ramp_y := lerpf(a.y, b.y, t)
			best = lerpf(ramp_y, best, smoothstep(4.0, 8.0, distance)) if best > 0 else ramp_y
	return best


## How far an island's rim lies from its middle, that way.
func island_edge(i: int, bearing: float) -> float:
	if floating:
		return AstraLand.rim(i, bearing)
	var g := islands[i]
	return g.z * (1.0 + _noise.get_noise_2d(cos(bearing) * 60.0 + g.x, sin(bearing) * 60.0 + g.y) * _island_wobble[i] * 2.0)


## Which island a place is over, or -1.
func island_at(x: float, z: float, margin := 0.0) -> int:
	for i in islands.size():
		var g := islands[i]
		if Vector2(x - g.x, z - g.y).length() < island_edge(i, atan2(z - g.y, x - g.x)) + margin:
			return i
	return -1


## Bridges that are solid things of their own, with nothing under them: the Mists' between islands,
## and an island's rope bridges over its ravines. They start at the edge of the land each side.
func ledge_bridges() -> bool:
	return not islands.is_empty() or not isle.is_empty()


func has_islands() -> bool:
	return not islands.is_empty()


## The height of the nearest island: what something hovering over the void should stay level with.
func island_floor(x: float, z: float) -> float:
	var best := INF
	var y := 0.0
	for g: Vector4 in islands:
		var d := Vector2(x - g.x, z - g.y).length() - g.z
		if d < best:
			best = d
			y = g.w
	return y


func hill(x: float, z: float, height_m: float, sigma: float) -> void:
	_hills.append(Vector4(x, z, height_m, sigma))


## A height with a flat top and cliffs all round (Fontanova's Acropolis and ridges): top metres high,
## its rim radius metres out (stretch scales that along and across yaw), its cliffs edge metres from
## rim to foot, the rim ragged by rag of the radius. It only ever raises the land.
var _mesas: Array[Dictionary] = []
func mesa(x: float, z: float, radius: float, top: float, edge: float, rag := 0.12, stretch := Vector2.ONE, yaw := 0.0) -> void:
	_mesas.append({"c": Vector2(x, z), "r": radius, "top": top, "edge": maxf(edge, 0.5), "rag": rag, "s": stretch, "cos": cos(yaw), "sin": sin(yaw),
		"reach": radius * maxf(stretch.x, stretch.y) * (1.0 + rag) + edge + 2.0, "seed": float(_mesas.size()) * 97.0})


func _apply_mesa(m: Dictionary, x: float, z: float, h: float) -> float:
	var c: Vector2 = m["c"]
	var dx := x - c.x
	var dz := z - c.y
	var reach: float = m["reach"]
	if dx * dx + dz * dz > reach * reach:
		return h
	var cs: float = m["cos"]
	var sn: float = m["sin"]
	var st: Vector2 = m["s"]
	var lx := (dx * cs + dz * sn) / st.x
	var lz := (-dx * sn + dz * cs) / st.y
	var q := Vector2(lx, lz)
	var bearing := atan2(lz, lx)
	var seed: float = m["seed"]
	# A ragged rim: broad bays and capes, and smaller notches in them.
	var rag: float = m["rag"]
	var rim: float = float(m["r"]) * (1.0 + rag * (_noise.get_noise_2d(cos(bearing) * 60.0 + seed, sin(bearing) * 60.0 - seed) * 2.0
		+ _noise.get_noise_2d(cos(bearing) * 170.0 - seed, sin(bearing) * 170.0 + seed) * 0.9))
	var out := (q.length() - rim) * minf(st.x, st.y)
	var edge: float = m["edge"]
	var top: float = m["top"]
	if out >= edge:
		return h
	var k := 1.0 - smoothstep(0.0, edge, out)
	# The cliff face is rock: broken, buttressed, never a smooth ramp.
	var face := k * (1.0 - k) * 4.0
	var rock := _detail.get_noise_2d(x * 3.1 + seed, z * 3.1) * 1.4 * face
	return maxf(h, lerpf(h, top, k) + rock)


## Ground stepped into level shelves step metres apart, each riser short and steep (the olive
## terraces), within radius metres of a point, fading out over feather.
var _terraced: Array[Dictionary] = []
func shelves(x: float, z: float, radius: float, step: float, feather := 8.0) -> void:
	_terraced.append({"c": Vector2(x, z), "r": radius, "step": step, "f": feather})


func _apply_terrace(t: Dictionary, x: float, z: float, h: float) -> float:
	var d := Vector2(x, z).distance_to(t["c"])
	var r: float = t["r"]
	if d >= r or h < 1.0:
		return h
	var step: float = t["step"]
	var q := h / step
	var fl := floorf(q)
	# Each riser takes the last 45% of the shelf: steep enough to read as a terrace, gentle enough to
	# walk up (a dry-stone wall is drawn along it, FontaBuilder.terrace_walls).
	var stepped := (fl + smoothstep(0.55, 1.0, q - fl)) * step
	return lerpf(h, stepped, 1.0 - smoothstep(r - float(t["f"]), r, d))


## Chasms: falling into one is death (the Ravine of Fontanova). Each is a line and its half width.
var chasms: Array[Dictionary] = []
const CHASM_DEATH := 2.0 # below this height in a chasm, you have fallen
func chasm(line: Array[Vector2], half: float) -> void:
	chasms.append({"p": line, "half": half})


func in_chasm(x: float, z: float) -> bool:
	var at := Vector2(x, z)
	for c: Dictionary in chasms:
		var pts: Array[Vector2] = c["p"]
		for i in pts.size() - 1:
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at, pts[i], pts[i + 1])) < float(c["half"]):
				return true
	return false


## A level platform, blended into the land around it. half is half its size, yaw how far it is turned.
func level(centre: Vector2, half: Vector2, yaw: float, y: float, margin := 5.0) -> void:
	_pads.append(_pad(centre, half, yaw, y, margin))
	_pad_cells.clear()


## The same, at about the height the land has there, for something that has just been set down.
func level_auto(centre: Vector2, half: Vector2, yaw: float, margin := 3.0) -> void:
	_auto_pads.append(_pad(centre, half, yaw, 0.0, margin))
	_pad_cells.clear()


func _pad(centre: Vector2, half: Vector2, yaw: float, y: float, margin: float) -> Dictionary:
	var reach := half.length() + margin
	return {"c": centre, "h": half, "cos": cos(yaw), "sin": sin(yaw), "y": y, "margin": margin, "reach2": reach * reach}


func set_river(line: Array[Vector2], width: float) -> void:
	river = line
	river_width = width


## A road cut into the land. Points are (x, y, z), and the height runs along them.
func cut(points: Array[Vector3], half_width: float, margin := 3.0) -> void:
	# Each stretch's reach on the ground, so the land far from it skips it cheaply (Campanara's roads
	# wind over the whole mountain: every vertex of the land once measured itself against every stretch).
	var boxes: Array[Rect2] = []
	for i in points.size() - 1:
		var a := Vector2(points[i].x, points[i].z)
		var e := Vector2(points[i + 1].x, points[i + 1].z)
		boxes.append(Rect2(a, Vector2.ZERO).expand(e).grow(half_width + margin))
	_cuts.append({"p": points, "w": half_width, "margin": margin, "boxes": boxes})


## `suspended`: a bridge hung over open land (Campanara's Bell Bridge), solid only in its own deck's
## colliders: the land under it stays the land, to walk beneath it, not a bank raised to the deck.
func bridge(a: Vector2, b: Vector2, hump: float, half := 5.0, suspended := false) -> void:
	var deck := {"a": a, "b": b, "hump": hump, "ya": 0.0, "yb": 0.0, "half": half, "suspended": suspended}
	_cache_deck(deck)
	_bridges.append(deck)
	if deck.get("suspended", false):
		_hung.append(deck)


## A jetty: a deck that runs out from the land at `a` and ends over nothing at `b`, level all the way.
func pier(a: Vector2, b: Vector2, half: float) -> void:
	bridge(a, b, 0.0, half)
	_bridges.back()["pier"] = true


func ford(centre: Vector2, half: Vector2, yaw: float) -> void:
	_fords.append(_pad(centre, half, yaw, 0.0, 1.0))


## The same for the same land, whichever day it is worked out.
func signature() -> String:
	return "%d.%d.%d" % [hash(visual), hash(walk), bake_revision]


func bake() -> void:
	_pad_cells.clear()
	for p: Dictionary in _auto_pads:
		p["y"] = _natural(p["c"].x, p["c"].y)
	# Which pads reach each square of the land, in their order: a vertex then weighs only those near it
	# (Campanara has some two hundred; weighing each at every vertex took seconds).
	_pad_cells = {"auto": _bucket(_auto_pads), "fixed": _bucket(_pads)}
	if known_shape.size() == visual.size():
		visual = known_shape.duplicate()
		walk = known_shape.duplicate()
	else:
		for j in vertices_per_side:
			for i in vertices_per_side:
				var h := _shape(i * CELL - half_extent, j * CELL - half_extent)
				visual[j * vertices_per_side + i] = h
				walk[j * vertices_per_side + i] = h
		MapStore.keep_land(visual.duplicate())
	known_shape = PackedFloat32Array()
	_fill_trenches()
	if seen.is_valid():
		for j in vertices_per_side:
			for i in vertices_per_side:
				visual[j * vertices_per_side + i] = seen.call(i * CELL - half_extent, j * CELL - half_extent, walk[j * vertices_per_side + i])
	for b: Dictionary in _bridges:
		if ledge_bridges():
			var from: Vector2 = b["a"]
			var to: Vector2 = b["b"]
			b["a"] = _rim_towards(from, to)
			b["b"] = to if b.get("pier", false) else _rim_towards(to, from)
		_cache_deck(b)
		b["ya"] = _sample(visual, b["a"].x, b["a"].y)
		b["yb"] = b["ya"] if b.get("pier", false) else _sample(visual, b["b"].x, b["b"].y)
		_lay_deck(b)
	for f: Dictionary in _fords:
		_lay_ford(f)
	if tier.is_valid():
		if known_cut.is_empty():
			LandCut.run(self)
			MapStore.keep_cut({"mixed": mixed, "pieces": pieces, "borders": borders})
		else:
			mixed = known_cut["mixed"]
			pieces = known_cut["pieces"]
			borders = known_cut["borders"]
		known_cut = {}
	bake_revision += 1


## Trenches left where two pieces of a map's land are laid against each other (Campanara's tiers, roads and
## banks), which a body slid into and could not climb out of: [x, the height it is filled to, z] for each point
## of the land. Found by walking the whole map (tests/crawl.gd), kept with it (MapRoot.fills), LL-102.
var fills := PackedVector3Array()


func _fill_trenches() -> void:
	for f in fills:
		var k := roundi((f.z + half_extent) / CELL) * vertices_per_side + roundi((f.x + half_extent) / CELL)
		if k >= 0 and k < visual.size() and visual[k] < f.y:
			visual[k] = f.y
			walk[k] = f.y


## The land before anything is set down on it: hills, roughness, and the map's own platforms.
func _natural(x: float, z: float) -> float:
	if shape.is_valid():
		return shape.call(x, z, _noise.get_noise_2d(x, z))
	var d := Vector2(x, z).length()
	var h := (_noise.get_noise_2d(x, z) * roughness + _detail.get_noise_2d(x, z) * 0.5) * smoothstep(calm_radius, calm_radius + 48.0, d)
	if not sea.is_empty():
		# All of it the seabed, rippled with sand bars, and the hills islands standing out of it.
		h = float(sea["floor"]) + _detail.get_noise_2d(x * 0.6, z * 0.6) * 0.22 + _noise.get_noise_2d(x * 1.7 + 300.0, z * 1.7) * 0.25
	for g in _hills:
		var dx := x - g.x
		var dz := z - g.y
		h += g.z * exp(-(dx * dx + dz * dz) / (2.0 * g.w * g.w))
	for t: Dictionary in _terraced:
		h = _apply_terrace(t, x, z, h)
	for m: Dictionary in _mesas:
		h = _apply_mesa(m, x, z, h)
	if not coast.is_empty():
		h = _shore(x, z, h)
	if not isle.is_empty():
		h = _isle_shore(x, z, h)
	for p: Dictionary in _pads_near("fixed", _pads, x, z):
		h = _apply_pad(p, x, z, h)
	return h


## The Lantern Road: the whole map is drowned flats at this height, with no shore at all. Hills are
## islands standing out of it, and roads cut across it are causeways.
var sea := {}
func set_sea(floor_y: float) -> void:
	sea = {"floor": floor_y}


## Makes this map an island (see isle): its shore lies shore[k] metres from the middle at bearings
## evenly spaced round from the east (+X) towards the south (+Z), smoothly joined, and wobbles in
## and out by up to wobble of that besides.
func set_isle(shore: PackedFloat32Array, wobble: float) -> void:
	isle = {"shore": shore, "wobble": wobble}


## The island's edge at this bearing: how far out from the middle the shore lies.
func isle_edge(x: float, z: float) -> float:
	var shore: PackedFloat32Array = isle["shore"]
	var n := shore.size()
	var a := fposmod(atan2(z, x), TAU) / TAU * n
	var k := int(a)
	var t := a - k
	# Catmull-Rom through the bearings either side, so bays and capes curve rather than kink.
	var p0 := shore[(k - 1 + n) % n]
	var p1 := shore[k % n]
	var p2 := shore[(k + 1) % n]
	var p3 := shore[(k + 2) % n]
	var r := 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t)
	var b := atan2(z, x)
	return r * (1.0 + _noise.get_noise_2d(cos(b) * 90.0 + 410.0, sin(b) * 90.0 - 90.0) * float(isle["wobble"]) * 2.0)


## How far past the shore this point is: negative on the island, positive out at sea.
func isle_past(x: float, z: float) -> float:
	return Vector2(x, z).length() - isle_edge(x, z)


## The land meeting the sea: where it is low it runs down in a long beach, where it stands high it
## falls into the water as a cliff; past the shore the seabed shelves away into the deep.
func _isle_shore(x: float, z: float, h: float) -> float:
	var past := isle_past(x, z)
	var land := maxf(h, ISLE_LAND + _detail.get_noise_2d(x * 0.7, z * 0.7) * 0.25)
	var seabed := lerpf(ISLE_SEA_Y - 0.4, ISLE_FLOOR, smoothstep(0.0, ISLE_SHELF, past)) + _detail.get_noise_2d(x * 0.6, z * 0.6) * 0.3 + _noise.get_noise_2d(x * 1.7 + 300.0, z * 1.7) * 0.35
	# High ground keeps its height almost to the water: a cliff. Low ground slopes away: a beach.
	var high := smoothstep(5.0, 12.0, land)
	var taper := lerpf(26.0, 2.2, high)
	var beach := lerpf(land, ISLE_SEA_Y + 0.15, smoothstep(-taper, 0.0, past) * (1.0 - high))
	var cliff_foot := lerpf(beach, seabed, smoothstep(-taper * 0.5, 1.5, past))
	return lerpf(beach if past < -taper else cliff_foot, seabed, smoothstep(0.0, 6.0, past))


## Whether the ground here lies under the island's sea, and how deep: 0 on dry land.
func isle_depth(x: float, z: float) -> float:
	if isle.is_empty():
		return 0.0
	if not chasms.is_empty() and in_chasm(x, z):
		return 0.0 # the Ravine's floor lies below the sea, but it is a fall, not the sea: no wall round it
	return maxf(0.0, ISLE_SEA_Y - ground_height(x, z))


## A map by the sea: Port Vael's coast, the Lantern Road's drowned flats, or an island.
func seaside() -> bool:
	return not coast.is_empty() or not sea.is_empty() or not isle.is_empty()


## Sets the shore (see coast).
func set_coast(wall_z: float, flats_end: float, top: float, low: float, bay_half: float) -> void:
	coast = {"z": wall_z, "end": flats_end, "top": top, "low": low, "half": bay_half}


## The land along the shore: the flats sloping away from the harbour wall, rippled with sand bars and
## shallow channels; the open sea beyond them; the headlands either side keeping their own ground
## until they too end in the sea.
func _shore(x: float, z: float, h: float) -> float:
	var z0: float = coast["z"]
	var z1: float = coast["end"]
	if z <= z0 - 2.0:
		return h
	var flats := lerpf(float(coast["top"]), float(coast["low"]), clampf((z - z0) / (z1 - z0), 0.0, 1.0))
	flats += _detail.get_noise_2d(x * 0.6, z * 0.6) * 0.22 + _noise.get_noise_2d(x * 1.7 + 300.0, z * 1.7) * 0.3
	var sea := lerpf(flats, SEA_Y, smoothstep(z1, z1 + 10.0, z))
	var bay := 1.0 - smoothstep(float(coast["half"]), float(coast["half"]) + 12.0, absf(x))
	var shore := lerpf(h, sea, smoothstep(z0 - 2.0, z0 + 1.0, z) * bay)
	return lerpf(shore, SEA_Y, smoothstep(z1 + 10.0, z1 + 22.0, z))


## Whether this is the open sea beyond the flats.
func open_sea(x: float, z: float) -> bool:
	return not coast.is_empty() and z > float(coast["end"]) and height(x, z) < SEA_DEEP


func _apply_pad(p: Dictionary, x: float, z: float, h: float) -> float:
	var c: Vector2 = p["c"]
	var dx := x - c.x
	var dz := z - c.y
	if dx * dx + dz * dz > float(p["reach2"]):
		return h
	var half: Vector2 = p["h"]
	var lx := absf(dx * float(p["cos"]) - dz * float(p["sin"])) - half.x
	var lz := absf(dx * float(p["sin"]) + dz * float(p["cos"])) - half.y
	var dist := Vector2(maxf(lx, 0.0), maxf(lz, 0.0)).length()
	var margin: float = p["margin"]
	if dist >= margin:
		return h
	return lerpf(float(p["y"]), h, smoothstep(0.0, margin, dist))


func _shape(x: float, z: float) -> float:
	if not islands.is_empty():
		return _island_shape(x, z)
	var h := _natural(x, z)
	var near := _pads_near("auto", _auto_pads, x, z)
	for p: Dictionary in near:
		h = _apply_pad(p, x, z, h)
	for c: Dictionary in _cuts:
		h = _apply_cut(c, x, z, h)
	if river.is_empty():
		for pad: Dictionary in near: h = _apply_pad(pad, x, z, h)
		return h
	# Hollows in the land stay above the water, or they would be pits with no water in them.
	h = maxf(h, WATER_Y + 0.3)
	var dist := river_distance(x, z)
	if dist < river_width + BANK:
		h = lerpf(BED_Y, minf(h, 2.2), smoothstep(river_width - 1.2, river_width + BANK, dist))
	for pad: Dictionary in near: h = _apply_pad(pad, x, z, h)
	return h


const PAD_CELL := 16.0
var _pad_cells := {}
const _NO_PADS: Array[Dictionary] = []


func _bucket(pads: Array[Dictionary]) -> Dictionary:
	var cells := {}
	for p: Dictionary in pads:
		var c: Vector2 = p["c"]
		var reach := sqrt(float(p["reach2"]))
		for cx in range(floori((c.x - reach) / PAD_CELL), floori((c.x + reach) / PAD_CELL) + 1):
			for cz in range(floori((c.y - reach) / PAD_CELL), floori((c.y + reach) / PAD_CELL) + 1):
				var key := Vector2i(cx, cz)
				if not cells.has(key):
					var list: Array[Dictionary] = []
					cells[key] = list
				(cells[key] as Array[Dictionary]).append(p)
	return cells


## The pads that may reach (x, z): from the squares while baking, else all of them.
func _pads_near(which: String, all: Array[Dictionary], x: float, z: float) -> Array[Dictionary]:
	if not _pad_cells.has(which):
		return all
	var cells: Dictionary = _pad_cells[which]
	var key := Vector2i(floori(x / PAD_CELL), floori(z / PAD_CELL))
	return cells[key] if cells.has(key) else _NO_PADS


func _apply_cut(c: Dictionary, x: float, z: float, h: float) -> float:
	var pts: Array[Vector3] = c["p"]
	var boxes: Array[Rect2] = c["boxes"]
	var best := INF
	var best_y := h
	var at := Vector2(x, z)
	for i in pts.size() - 1:
		if not boxes[i].has_point(at):
			continue
		var a := Vector2(pts[i].x, pts[i].z)
		var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		var ab := b - a
		var t := clampf((at - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d := at.distance_to(a + ab * t)
		if d < best:
			best = d
			best_y = lerpf(pts[i].y, pts[i + 1].y, t)
	var w: float = c["w"]
	var margin: float = c["margin"]
	if best >= w + margin:
		return h
	return lerpf(best_y, h, smoothstep(w, w + margin, best))


func river_distance(x: float, z: float) -> float:
	var best := INF
	var at := Vector2(x, z)
	for i in river.size() - 1:
		var ab := river[i + 1] - river[i]
		var t := clampf((at - river[i]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, at.distance_to(river[i] + ab * t))
	return best


## Standing in the river, shallows and ford included. A bridge is well above this.
## A pool on an island, with its streams: nothing to do with crossing, but nothing should lie in one.
## `top` is its water's height, where it has one to wade in (water_top); `reach` how far from its middle
## the water goes.
func add_pool(at: Vector2, radius: float, top := -INF, reach := 0.0) -> void:
	_pools.append(Vector3(at.x, at.y, radius))
	_pool_tops.append(Vector3(top, maxf(reach, radius), 0.0))
	_wet.clear()


## `top_from` and `top_to` are its water's height at each end, where it has one to wade in; with
## `flows`, it carries you from `from` towards `to` (water_flow). (An island pool's outflows run over
## the land's edge, so they do not.)
func add_stream(from: Vector2, to: Vector2, half_width: float, top_from := -INF, top_to := -INF, flows := false) -> void:
	_streams.append([from, to, half_width, top_from, top_to, flows])
	_wet.clear()


## The height of the water of a pool or stream at this point, or -INF where there is none (the Village's
## river is in_water). Someone whose feet are under it is wading (Player.WADE_SPEED).
func water_top(x: float, z: float) -> float:
	if not _may_be_wet(x, z):
		return -INF
	var p := Vector2(x, z)
	for i in _pools.size():
		var top: Vector3 = _pool_tops[i]
		if top.x > -INF and p.distance_to(Vector2(_pools[i].x, _pools[i].y)) < top.y:
			return top.x
	for st: Array in _streams:
		if float(st[3]) == -INF:
			continue
		var a: Vector2 = st[0]
		var ab: Vector2 = st[1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if (a + ab * t).distance_to(p) < float(st[2]):
			return lerpf(float(st[3]), float(st[4]), t)
	return -INF


## Whether any pool or stream comes near this square of WET metres: every walker asks for the water's height at every
## step, and nearly all of the land is dry.
const WET := 4.0
var _wet := PackedByteArray()
var _wet_side := 0


func _may_be_wet(x: float, z: float) -> bool:
	if _wet.is_empty():
		_wet_side = ceili(half_extent * 2.0 / WET) + 1
		_wet.resize(_wet_side * _wet_side)
		for i in _pools.size():
			if _pool_tops[i].x > -INF:
				var middle := Vector2(_pools[i].x, _pools[i].y)
				_mark_wet(middle, middle, _pool_tops[i].y)
		for st: Array in _streams:
			if float(st[3]) > -INF:
				_mark_wet(st[0], st[1], float(st[2]))
	var i := int((x + half_extent) / WET)
	var j := int((z + half_extent) / WET)
	return i < 0 or j < 0 or i >= _wet_side or j >= _wet_side or _wet[j * _wet_side + i] == 1


func _mark_wet(a: Vector2, b: Vector2, reach: float) -> void:
	var off := Vector2(half_extent, half_extent)
	var room := reach + WET * 0.75 # (half a square's diagonal, and a little)
	var from := ((a.min(b) + off - Vector2(room, room)) / WET).floor()
	var to := ((a.max(b) + off + Vector2(room, room)) / WET).ceil()
	for j in range(maxi(0, int(from.y)), mini(_wet_side - 1, int(to.y)) + 1):
		for i in range(maxi(0, int(from.x)), mini(_wet_side - 1, int(to.x)) + 1):
			var middle := Vector2(i + 0.5, j + 0.5) * WET - off
			if Geometry2D.get_closest_point_to_segment(middle, a, b).distance_to(middle) <= room:
				_wet[j * _wet_side + i] = 1


## Which way a stream carries you here, or nothing (still water, or none).
func water_flow(x: float, z: float) -> Vector2:
	var p := Vector2(x, z)
	for st: Array in _streams:
		if float(st[3]) == -INF:
			continue
		var a: Vector2 = st[0]
		var ab: Vector2 = st[1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if (a + ab * t).distance_to(p) < float(st[2]):
			return ab.normalized() if st[5] else Vector2.ZERO
	return Vector2.ZERO


func in_pool(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	for w: Vector3 in _pools:
		if p.distance_to(Vector2(w.x, w.y)) < w.z + 1.0:
			return true
	for st: Array in _streams:
		if Geometry2D.get_closest_point_to_segment(p, st[0], st[1]).distance_to(p) < float(st[2]) + 0.8:
			return true
	return false


func in_water(x: float, z: float) -> bool:
	return height(x, z) < WATER_Y + 0.03 and not river.is_empty()


## Which way the river runs at the nearest point to here.
func river_flow(x: float, z: float) -> Vector2:
	var best := INF
	var flow := Vector2.ZERO
	var at := Vector2(x, z)
	for i in river.size() - 1:
		var ab := river[i + 1] - river[i]
		var t := clampf((at - river[i]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := at.distance_squared_to(river[i] + ab * t)
		if d < best:
			best = d
			flow = ab.normalized()
	return flow


func deck_y(b: Dictionary, s: float) -> float:
	if ledge_bridges():
		# Dead level for the first and last few metres, right over the land's edge, so that the
		# slope only starts once you are clear of it and there is no lip to walk into.
		var length: float = b["length"]
		var flat := minf(DECK_FLAT / maxf(length, 0.01), 0.3)
		var r := clampf((s - flat) / (1.0 - flat * 2.0), 0.0, 1.0)
		var bulge := sin(r * PI)
		return lerpf(float(b["ya"]), float(b["yb"]), r) + float(b["hump"]) * bulge * bulge + 0.03
	return lerpf(float(b["ya"]), float(b["yb"]), s) + float(b["hump"]) * sin(s * PI)


func bridges() -> Array[Dictionary]:
	return _bridges


## A bridge starts where the land stops, level with it, so that it meets the ground on both sides.
func _rim_towards(from: Vector2, to: Vector2) -> Vector2:
	var along := (to - from).normalized()
	if floating:
		var i := island_at(from.x, from.y)
		var g := islands[maxi(i, 0)]
		var at := from
		while Vector2(at.x - g.x, at.y - g.y).length() < island_edge(maxi(i, 0), atan2(at.y - g.y, at.x - g.x)) - 1.3:
			at += along * 0.25
		# And in again to where the ground is as high as it is further in: an end on the rounded rim would meet a
		# wall of earth as tall as a person (LL-091).
		for n in 28:
			var p := at - along * n * 0.25
			var top := maxf(_sample(visual, p.x - along.x * 1.2, p.y - along.y * 1.2), _sample(visual, p.x - along.x * 2.4, p.y - along.y * 2.4))
			if _sample(visual, p.x, p.y) > top - 0.12:
				return p - along * 0.25
		return at
	var level := _sample(visual, from.x, from.y)
	var last := from
	for n in int(from.distance_to(to) / 0.25):
		var p := from + along * n * 0.25
		if _sample(visual, p.x, p.y) < level - 0.35:
			break
		last = p
	# And a little further in, so that the deck passes over the land's rounded edge.
	return last - along * 1.2


func _lay_deck(b: Dictionary) -> void:
	if b.get("suspended", false):
		return
	var a: Vector2 = b["a"]
	var e: Vector2 = b["b"]
	var along := (e - a).normalized()
	var length := a.distance_to(e)
	for j in vertices_per_side:
		for i in vertices_per_side:
			var at := Vector2(i * CELL - half_extent, j * CELL - half_extent) - a
			var run := at.dot(along)
			var side := absf(at.dot(along.orthogonal()))
			if ledge_bridges():
				# Over the void this is only where mobs stand, a little wider than the deck so that they
				# never read the bottom of the sky. The player stands on the deck itself.
				if run < -CELL or run > length + CELL or side > float(b["half"]) + CELL * 1.5:
					continue
				walk[j * vertices_per_side + i] = maxf(deck_y(b, clampf(run / length, 0.0, 1.0)), visual[j * vertices_per_side + i])
				continue
			if run < 0.0 or run > length or side > 5.0:
				continue
			var y := deck_y(b, run / length)
			# The very ends meet the road, whatever the land is doing there.
			if run < 2.0 or length - run < 2.0:
				y = maxf(y, walk[j * vertices_per_side + i])
			walk[j * vertices_per_side + i] = y


## The stream runs over it, ankle deep, so you can wade across but feel the current as you do.
func _lay_ford(f: Dictionary) -> void:
	var c: Vector2 = f["c"]
	var half: Vector2 = f["h"]
	for j in vertices_per_side:
		for i in vertices_per_side:
			var dx := i * CELL - half_extent - c.x
			var dz := j * CELL - half_extent - c.y
			if dx * dx + dz * dz > float(f["reach2"]) * 1.2:
				continue
			var lx := absf(dx * float(f["cos"]) - dz * float(f["sin"]))
			var lz := absf(dx * float(f["sin"]) + dz * float(f["cos"]))
			var y := WATER_Y - 0.2
			if lx < half.x + 1.0 and lz < half.y + 1.0 and visual[j * vertices_per_side + i] < y:
				visual[j * vertices_per_side + i] = y
				walk[j * vertices_per_side + i] = y


func _sample(a: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + half_extent) / CELL, 0.0, vertices_per_side - 1.001)
	var fz := clampf((z + half_extent) / CELL, 0.0, vertices_per_side - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var k := j * vertices_per_side + i
	return lerpf(lerpf(a[k], a[k + 1], u), lerpf(a[k + vertices_per_side], a[k + vertices_per_side + 1], u), v)


## Standing height at a point. Called very often, so it is only a little arithmetic.
func height(x: float, z: float) -> float:
	# (_sample written out: this is asked some forty times a frame)
	var fx := clampf((x + half_extent) / CELL, 0.0, vertices_per_side - 1.001)
	var fz := clampf((z + half_extent) / CELL, 0.0, vertices_per_side - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var k := j * vertices_per_side + i
	if not mixed.is_empty() and mixed[k]:
		return tier_height.call(tier.call(x, z), x, z)
	return lerpf(lerpf(walk[k], walk[k + 1], u), lerpf(walk[k + vertices_per_side], walk[k + vertices_per_side + 1], u), fz - j)


func ground_height(x: float, z: float) -> float:
	return _sample(visual, x, z) if mixed.is_empty() else height(x, z)


## The height of the ground as it is drawn (patch_mesh's two triangles to a cell), which on a steep
## cell can stand well off the smooth sample above: what anything meant to hide the ground (a wall's
## facing) must stand clear of.
func mesh_height(x: float, z: float) -> float:
	if not mixed.is_empty():
		return height(x, z)
	var fx := clampf((x + half_extent) / CELL, 0.0, vertices_per_side - 1.001)
	var fz := clampf((z + half_extent) / CELL, 0.0, vertices_per_side - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var k := j * vertices_per_side + i
	var h00 := visual[k]
	var h10 := visual[k + 1]
	var h01 := visual[k + vertices_per_side]
	var h11 := visual[k + vertices_per_side + 1]
	if u + v <= 1.0:
		return h00 + (h10 - h00) * u + (h01 - h00) * v
	return h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v)


func slope(x: float, z: float) -> float:
	var dx := height(x + 0.5, z) - height(x - 0.5, z)
	var dz := height(x, z + 0.5) - height(x, z - 0.5)
	return Vector2(dx, dz).length()


## Static bridge geometry; refreshed after baking adjusts island rim endpoints.
func _cache_deck(b: Dictionary) -> void:
	var span: Vector2 = b["b"] - b["a"]
	b["length"] = span.length()
	b["along"] = span.normalized()
	b["across"] = Vector2(b["along"]).orthogonal()
	# Conservative bounds include every approach margin used by the deck queries.
	var a: Vector2 = b["a"]
	var end: Vector2 = b["b"]
	b["bounds"] = Rect2(a.min(end), (end - a).abs()).grow(float(b["half"]) + 10.0)


## How far along a bridge, and how far to its side, a point is.
func _deck_place(b: Dictionary, x: float, z: float) -> Vector2:
	var at := Vector2(x, z) - Vector2(b["a"])
	return Vector2(at.dot(b["along"]), absf(at.dot(b["across"])))


func on_deck(x: float, z: float) -> bool:
	var point := Vector2(x, z)
	for b: Dictionary in _bridges:
		if b.get("dark", false) or not Rect2(b["bounds"]).has_point(point): continue
		var q := _deck_place(b, x, z)
		var length: float = b["length"]
		if ledge_bridges() or b.get("suspended", false):
			if q.x > 0.0 and q.x < length and q.y < float(b["half"]) + 0.2:
				return true
			continue
		if q.x > -5.0 and q.x < length + 5.0 and q.y < 5.0:
			return true
	return false


## On a bridge or just coming up to one.
func near_deck(x: float, z: float) -> bool:
	var point := Vector2(x, z)
	for b: Dictionary in _bridges:
		if not Rect2(b["bounds"]).has_point(point): continue
		var q := _deck_place(b, x, z)
		if q.x > -6.0 and q.x < float(b["length"]) + 6.0 and q.y < float(b["half"]) + 3.0:
			return true
	return false


func over_water_on_deck(x: float, z: float) -> bool:
	var point := Vector2(x, z)
	for b: Dictionary in _bridges:
		if not Rect2(b["bounds"]).has_point(point): continue
		var q := _deck_place(b, x, z)
		if q.x > 0.0 and q.x < float(b["length"]) and q.y < 3.0:
			return true
	return false


## The deck of a suspended bridge over this spot (Campanara's Bell Bridge), or NAN: what walks on it
## stands at this height (World.ground_at), what walks under it on the land.
func suspended_deck_y(x: float, z: float) -> float:
	if _hung.is_empty():
		return NAN
	var point := Vector2(x, z)
	for b: Dictionary in _hung:
		if not Rect2(b["bounds"]).has_point(point):
			continue
		var q := _deck_place(b, x, z)
		var length: float = b["length"]
		if q.x > -0.5 and q.x < length + 0.5 and q.y < float(b["half"]) + 0.3:
			return deck_y(b, clampf(q.x / length, 0.0, 1.0))
	return NAN


func is_walkable(x: float, z: float) -> bool:
	if not islands.is_empty():
		if on_deck(x, z):
			return true
		var dx := ground_height(x + 0.5, z) - ground_height(x - 0.5, z)
		var dz := ground_height(x, z + 0.5) - ground_height(x, z - 0.5)
		return ground_height(x, z) > 0.0 and Vector2(dx, dz).length() < STEEP
	if on_deck(x, z):
		return true # a bridge's deck, whatever lies under it
	if deep_water(x, z):
		return false
	return slope(x, z) < STEEP


## `is_walkable` in the middle of every square metre, row by row, 1 where it is: what closes a map to walkers and what
## finds the ground in reach both ask it of the whole land. Worked out from one height a metre rather than five a
## square (a third to a half of the time), and kept until the land or a bridge changes.
var _open := PackedByteArray()
var _open_for := []


func open_cells() -> PackedByteArray:
	var key := [bake_revision, _bridges.map(func(b: Dictionary) -> bool: return b.get("dark", false))]
	if not _open.is_empty() and _open_for == key:
		return _open
	_open_for = key
	var side := half_extent * 2
	var name_of := "%s|%s" % [signature(), key]
	_open = MapStore.cells_for(name_of)
	if _open.size() == side * side:
		return _open
	_work_out_open(side)
	MapStore.keep_cells(name_of, _open)
	return _open


func _work_out_open(side: int) -> void:
	_open = PackedByteArray()
	_open.resize(side * side)
	if tier.is_valid():
		_open = LandCut.open_cells(self)
		return
	if not islands.is_empty():
		for z in side:
			for x in side:
				_open[z * side + x] = int(is_walkable(x - half_extent + 0.5, z - half_extent + 0.5))
		return
	var wide := side + 1
	var h := PackedFloat32Array()
	h.resize(wide * wide)
	for z in wide:
		for x in wide:
			h[z * wide + x] = height(x - half_extent, z - half_extent)
	var decks: Array[Rect2] = []
	for b: Dictionary in _bridges:
		decks.append(b["bounds"])
	var wet := not river.is_empty() or not coast.is_empty() or not isle.is_empty()
	var steep := STEEP * STEEP
	var deepest := (maxf(WATER_Y, maxf(SEA_DEEP, ISLE_SEA_Y)) + 3.0) * 4.0 # (only low ground can be under water)
	for z in side:
		for x in side:
			var k := z * wide + x
			var a := h[k]
			var b := h[k + 1]
			var c := h[k + wide]
			var d := h[k + wide + 1]
			var px := x - half_extent + 0.5
			var pz := z - half_extent + 0.5
			var dx := (b + d - a - c) * 0.5
			var dz := (c + d - a - b) * 0.5
			var open := dx * dx + dz * dz < steep
			if open and wet and a + b + c + d < deepest and deep_water(px, pz):
				open = false
			if not open:
				for box in decks:
					if box.has_point(Vector2(px, pz)):
						open = on_deck(px, pz)
						break
			_open[z * side + x] = int(open)


## Water too deep to wade: only in the river's own bed. Low ground anywhere else (Mist Bastion has
## no river at all) is a dry hollow you walk through.
func deep_water(x: float, z: float) -> bool:
	return (height(x, z) < WATER_Y - WADE and by_river(x, z)) or open_sea(x, z) or (not isle.is_empty() and isle_depth(x, z) > WADE)


## Whether this spot is in or beside the river's course.
func by_river(x: float, z: float) -> bool:
	var at := Vector2(x, z)
	var reach := river_width + BANK * 0.5
	for i in river.size() - 1:
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, river[i], river[i + 1])) <= reach:
			return true
	return false


## The physics ground, 1 m a sample, as big as the map.
func collision_shape() -> Shape3D:
	if tier.is_valid():
		var whole := LandCut.ground_faces(self)
		whole.append_array(LandCut.wall_faces(self))
		var cut := ConcavePolygonShape3D.new()
		cut.backface_collision = true
		cut.set_faces(whole)
		return cut
	var side := half_extent * 2 + 1
	var data := PackedFloat32Array()
	data.resize(side * side)
	for j in side:
		for i in side:
			# On the islands the bridges are separate solid things: there is nothing under them.
			data[j * side + i] = ground_height(i - half_extent, j - half_extent) if ledge_bridges() else height(i - half_extent, j - half_extent)
	var shape := HeightMapShape3D.new()
	shape.map_width = side
	shape.map_depth = side
	shape.map_data = data
	return shape


## Every metre that cannot be walked: runs of cells merged, so few boxes are needed.
## Returns rectangles in map coordinates.
func blocked_rects() -> Array[Rect2i]:
	var side := half_extent * 2
	var walk_on := open_cells()
	var open := {}
	var out: Array[Rect2i] = []
	for z in side:
		var runs := {}
		var x := 0
		while x < side:
			if walk_on[z * side + x]:
				x += 1
				continue
			var start := x
			while x < side and not walk_on[z * side + x]:
				x += 1
			runs[Vector2i(start, x)] = true
		for key: Vector2i in open.keys():
			if not runs.has(key):
				var r: Rect2i = open[key]
				out.append(r)
				open.erase(key)
		for key: Vector2i in runs:
			if open.has(key):
				var r: Rect2i = open[key]
				r.size.y += 1
				open[key] = r
			else:
				open[key] = Rect2i(key.x, z, key.y - key.x, 1)
	for key: Vector2i in open:
		out.append(open[key])
	return out


func _tint(x: float, z: float, h: float, steep: float, river_dist: float) -> Color:
	var n := _detail.get_noise_2d(x * 1.7, z * 1.7) * 0.5 + 0.5
	var far := _noise.get_noise_2d(z, x) * 0.5 + 0.5
	if paint.is_valid():
		return paint.call(x, z, h, n, far, steep)
	if isle.get("forest", false):
		# Selvaria's old forest: moss and shade-grass in deep greens, brown leaf litter in drifts, and
		# dark, mossy rock where it is steep.
		# Each part of it its own floor (SelvaFlora.ZONES, DEC-027): copper beech litter, black yew needles,
		# wet marsh, heather on the crags.
		var base := SelvaFlora.floor_at(x, z)
		var floor := base.lerp(base.lightened(0.18), n * 0.8).lerp(base.darkened(0.2), far * 0.5)
		floor = floor.lerp(Color(0.31, 0.24, 0.15), clampf(_noise.get_noise_2d(x * 3.1 + 77.0, z * 3.1) * 1.6 - 0.35, 0.0, 0.45) * (0.3 + SelvaFlora.litter_at(x, z)))
		return floor.lerp(Color(0.3, 0.32, 0.27), smoothstep(0.45, 0.8, steep))
	if floating:
		return AstraLand.floor_colour(x, z, n, far, steep)
	if not isle.is_empty():
		# An island of the Mediterranean in high summer: grass burnt gold, patches of green where the
		# ground holds water, red earth showing through, and pale limestone where it is steep.
		var island := Color(0.3, 0.35, 0.18).lerp(Color(0.2, 0.31, 0.17), n * 0.8).lerp(Color(0.42, 0.39, 0.23), far * 0.5)
		island = island.lerp(Color(0.5, 0.31, 0.2), clampf(_noise.get_noise_2d(x * 3.1 + 77.0, z * 3.1) * 1.6 - 0.25, 0.0, 0.55))
		return island.lerp(Color(0.66, 0.62, 0.55), smoothstep(0.45, 0.8, steep))
	var col := Color(0.25, 0.4, 0.19).lerp(Color(0.34, 0.44, 0.2), n).lerp(Color(0.2, 0.33, 0.2), far * 0.7)
	if h > 3.0:
		col = col.lerp(Color(0.36, 0.42, 0.26), clampf((h - 3.0) / 6.0, 0.0, 0.6))
	col = col.lerp(Color(0.36, 0.34, 0.32), smoothstep(0.42, 0.72, steep))
	if not islands.is_empty():
		var mossy := Color(0.13, 0.3, 0.17).lerp(Color(0.24, 0.4, 0.2), clampf(_noise.get_noise_2d(x * 2.0, z * 2.0) * 1.2 + 0.5, 0.0, 1.0))
		mossy = mossy.lerp(Color(0.34, 0.36, 0.32), clampf(_detail.get_noise_2d(x * 0.6, z * 0.6) * 2.0 - 0.35, 0.0, 0.55))
		return mossy.lerp(Color(0.34, 0.36, 0.38), smoothstep(0.42, 0.72, steep))
	if river_dist < river_width + BANK * 0.65:
		col = col.lerp(Color(0.32, 0.28, 0.2), 1.0 - smoothstep(river_width, river_width + BANK * 0.65, river_dist))
	return col


## The ground's own colour here, as the land is drawn (MapPanel paints the map with it).
func map_colour(x: float, z: float, h: float, steep: float) -> Color:
	return _tint(x, z, h, steep, river_distance(x, z) if not river.is_empty() else INF)


func _vertex_steep(i: int, j: int) -> float:
	var l := visual[j * vertices_per_side + maxi(i - 1, 0)]
	var r := visual[j * vertices_per_side + mini(i + 1, vertices_per_side - 1)]
	var d := visual[maxi(j - 1, 0) * vertices_per_side + i]
	var u := visual[mini(j + 1, vertices_per_side - 1) * vertices_per_side + i]
	return Vector2(r - l, u - d).length() / (2.0 * CELL)


## One mesh per patch of ground: a light then only costs shading on the patches it touches.
func patch_mesh(i0: int, j0: int, cells: int) -> ArrayMesh:
	if tones.size() != visual.size():
		tones.resize(visual.size())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := mini(cells, vertices_per_side - 1 - i0) + 1
	var d := mini(cells, vertices_per_side - 1 - j0) + 1
	for j in range(j0, j0 + d):
		for i in range(i0, i0 + w):
			var x := i * CELL - half_extent
			var z := j * CELL - half_extent
			var h := visual[j * vertices_per_side + i]
			var l := visual[j * vertices_per_side + maxi(i - 1, 0)]
			var r := visual[j * vertices_per_side + mini(i + 1, vertices_per_side - 1)]
			var b := visual[maxi(j - 1, 0) * vertices_per_side + i]
			var f := visual[mini(j + 1, vertices_per_side - 1) * vertices_per_side + i]
			var up := Vector3(l - r, 2.0 * CELL, b - f).normalized()
			var steep := _vertex_steep(i, j)
			if not mixed.is_empty() and _by_a_cut(i, j): # its neighbours may be on another level: only its own surface tells
				var own: int = tier.call(x, z)
				up = Vector3(float(tier_height.call(own, x - 0.5, z)) - float(tier_height.call(own, x + 0.5, z)), 1.0, float(tier_height.call(own, x, z - 0.5)) - float(tier_height.call(own, x, z + 0.5))).normalized()
				steep = Vector2(up.x, up.z).length() / maxf(up.y, 0.1)
			if floating:
				var rim := _rim_vertex(x, z)
				if rim != Vector3.INF:
					up = Vector3(x - rim.x, 0, z - rim.z).normalized() * 0.4 + Vector3.UP
					up = up.normalized()
					x = rim.x
					z = rim.z
					h = rim.y
			st.set_normal(up)
			var tone := _tint(x, z, h, steep, river_distance(x, z))
			tones[j * vertices_per_side + i] = tone
			st.set_color(tone)
			st.set_uv(Vector2(x, z) / 4.0)
			var covered := false
			if has_islands() and not floating:
				var radius := Vector2(x, z).length()
				covered = radius > 12.0 and radius < 58.0
				for rotunda: Array in MapIslands.ROTUNDAS:
					if Vector2(x, z).distance_to(rotunda[0]) < float(rotunda[1]) + 7.0: covered = true
			st.add_vertex(Vector3(x, h - (0.24 if covered else 0.0), z))
	var faces := 0
	var cut: Array[PackedVector3Array] = []
	for j in d - 1:
		for i in w - 1:
			var a := j * w + i
			if not islands.is_empty() and _all_void(i0 + i, j0 + j):
				continue
			if not mixed.is_empty() and mixed[(j0 + j) * vertices_per_side + i0 + i]:
				cut.append(pieces[(j0 + j) * vertices_per_side + i0 + i])
				continue
			if shape.is_valid() and _drawn_nowhere(i0 + i, j0 + j):
				continue
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(a + w)
			st.add_index(a + 1)
			st.add_index(a + w + 1)
			st.add_index(a + w)
			faces += 2
	var next := w * d
	var toned := {} # a corner of a piece -> its colour: each is a corner of several
	for piece in cut:
		for q in range(0, piece.size(), 3):
			var n := (piece[q + 2] - piece[q]).cross(piece[q + 1] - piece[q]).normalized()
			if piece[q].y < VOID_Y + 1.0:
				continue
			for v in 3:
				var at := piece[q + v]
				st.set_normal(n)
				# (its colour is its own surface's: that is told by its height)
				var tone: Variant = toned.get(at)
				if tone == null:
					tone = _tint(at.x, at.z, at.y, 0.0, INF)
					toned[at] = tone
				st.set_color(tone)
				st.set_uv(Vector2(at.x, at.z) / 4.0)
				st.add_vertex(at)
				st.add_index(next)
				next += 1
			faces += 1
	if faces == 0:
		return null # nothing but void: without an index its points would be drawn as slivers (LL-084)
	return st.commit()


## Whether any of the squares about a point of the land is cut.
func _by_a_cut(i: int, j: int) -> bool:
	for dj in 2:
		for di in 2:
			var x := i - di
			var z := j - dj
			if x >= 0 and z >= 0 and mixed[z * vertices_per_side + x]:
				return true
	return false


## A land by its own rule (`shape`) is not drawn where that rule says there is nothing (Rodamón's back).
func _drawn_nowhere(i: int, j: int) -> bool:
	var k := j * vertices_per_side + i
	return minf(minf(visual[k], visual[k + 1]), minf(visual[k + vertices_per_side], visual[k + vertices_per_side + 1])) < VOID_Y + 1.0


## Astravale's land ends in a clean edge: a point of the ground on or past the rim is drawn on the rim
## itself (MapAstra hangs the rock under it). INF: well inside, where it is.
func _rim_vertex(x: float, z: float) -> Vector3:
	var best := -1
	var least := INF
	var edge := 0.0
	for i in islands.size():
		var g := islands[i]
		var e := island_edge(i, atan2(z - g.y, x - g.x))
		var past := Vector2(x - g.x, z - g.y).length() - e
		if past < least:
			least = past
			best = i
			edge = e
	if best < 0 or least < -1.0:
		return Vector3.INF
	var c := Vector2(islands[best].x, islands[best].y)
	var at := c + (Vector2(x, z) - c).normalized() * edge
	var inside := c + (Vector2(x, z) - c).normalized() * (edge - 3.0)
	return Vector3(at.x, ground_height(inside.x, inside.y) - 0.25, at.y)


func _all_void(i: int, j: int) -> bool:
	var low := VOID_Y + 1.0
	return visual[j * vertices_per_side + i] < low and visual[j * vertices_per_side + i + 1] < low and visual[(j + 1) * vertices_per_side + i] < low and visual[(j + 1) * vertices_per_side + i + 1] < low


## Land beyond the edge of the map, rising away so the world seems to go on.
func skirt_mesh(sector: int) -> ArrayMesh:
	if not coast.is_empty():
		return _coast_skirt_mesh(sector)
	const STEP := 10.0
	const RINGS := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := int(float(half_extent * 2 + RINGS * STEP * 2) / STEP)
	var points := {}
	for u in along + 1:
		for v in RINGS + 1:
			var p := _skirt_point(sector, u, v, STEP, along)
			var near := Vector2(clampf(p.x, -half_extent, half_extent), clampf(p.y, -half_extent, half_extent))
			var out := p.distance_to(near)
			var y := ground_height(near.x, near.y) + out * 0.16 + (_noise.get_noise_2d(p.x, p.y) + 0.5) * minf(out * 0.2, 14.0)
			if paint.is_valid(): # sand: long dunes, no hills
				y = ground_height(near.x, near.y) + out * 0.045 + (1.0 - absf(sin(p.x * 0.021 + p.y * 0.013 + sin(p.y * 0.017) * 1.3))) * minf(out * 0.14, 9.0)
			elif not sea.is_empty():
				# Out to sea the world goes on as open water, not as hills: the seabed stays deep.
				y = SEA_Y - 2.0
			elif not isle.is_empty():
				y = ISLE_FLOOR - 1.0
			points[Vector2i(u, v)] = Vector3(p.x, y, p.y)
	for u in along:
		for v in RINGS:
			var a: Vector3 = points[Vector2i(u, v)]
			var b: Vector3 = points[Vector2i(u + 1, v)]
			var c: Vector3 = points[Vector2i(u, v + 1)]
			var d: Vector3 = points[Vector2i(u + 1, v + 1)]
			for tri: Array in [[a, b, c], [b, d, c]]:
				var n: Vector3 = ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
				if n.y > 0.0:
					tri.reverse()
				else:
					n = -n
				for q: Vector3 in tri:
					st.set_normal(n)
					st.set_color(paint.call(q.x, q.z, q.y, 0.5, 0.5, 0.0) if paint.is_valid() else Color(0.17, 0.27, 0.16).lerp(Color(0.28, 0.33, 0.24), clampf(q.y / 30.0, 0.0, 1.0)))
					st.set_uv(Vector2(q.x, q.z) / 4.0)
					st.add_vertex(q)
	return st.commit()


## Scenery outside the playable coast continues the same hills and cut roads as the land inside.
func coast_scenery_height(x: float, z: float) -> float:
	if maxf(absf(x), absf(z)) <= float(half_extent):
		return ground_height(x, z)
	return _shape(x, z)


## Leave room for a cut road continuing through the scenery beyond the land mesh.
func near_cut_road(at: Vector2, margin: float) -> bool:
	for cut: Dictionary in _cuts:
		var pts: Array[Vector3] = cut["p"]
		var width := float(cut["w"]) + margin
		for i in pts.size() - 1:
			var a := Vector2(pts[i].x, pts[i].z)
			var b := Vector2(pts[i + 1].x, pts[i + 1].z)
			if Geometry2D.get_closest_point_to_segment(at, a, b).distance_squared_to(at) < width * width:
				return true
	return false


## Join every baked border vertex exactly, including the corners. Four widening strips take the
## hills and the sea out beyond the play area without overlapping at the corners.
func _coast_skirt_mesh(sector: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := PackedVector3Array()
	for step: float in [0.0, 3.0, 7.0, 14.0, 24.0, 40.0, 64.0, 104.0, 156.0]:
		var edge := float(half_extent) + step
		var outer := PackedVector3Array()
		for i in vertices_per_side:
			var s := (float(i) / float(vertices_per_side - 1) * 2.0 - 1.0) * edge
			var p := Vector2(s, -edge)
			match sector:
				1: p.y = edge
				2: p = Vector2(-edge, s)
				3: p = Vector2(edge, s)
			outer.append(Vector3(p.x, coast_scenery_height(p.x, p.y), p.y))
		if not inner.is_empty():
			for i in vertices_per_side - 1:
				_coast_skirt_triangle(st, inner[i], inner[i + 1], outer[i])
				_coast_skirt_triangle(st, inner[i + 1], outer[i + 1], outer[i])
		inner = outer
	return st.commit()


func _coast_skirt_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	var points := [a, b, c] if n.y <= 0.0 else [c, b, a]
	if n.y < 0.0:
		n = -n
	for v: Vector3 in points:
		st.set_normal(n)
		st.set_color(Color(0.17, 0.27, 0.16).lerp(Color(0.28, 0.33, 0.24), clampf(v.y / 30.0, 0.0, 1.0)))
		st.set_uv(Vector2(v.x, v.z) / 4.0)
		st.add_vertex(v)


func _skirt_point(sector: int, u: int, v: int, step: float, along: int) -> Vector2:
	var s := -float(along) * step * 0.5 + u * step
	var o := float(half_extent) + v * step
	match sector:
		0: return Vector2(s, -o)
		1: return Vector2(s, o)
		2: return Vector2(-o, s)
	return Vector2(o, s)


## The strip of water along the river.
func water_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := river_width + BANK * 0.5
	var flow := 0.0
	for i in river.size() - 1:
		var a := river[i]
		var b := river[i + 1]
		var d := (b - a).normalized()
		var before := (a - river[i - 1]).normalized() if i > 0 else d
		var after := (river[i + 2] - b).normalized() if i < river.size() - 2 else d
		var na := (d + before).normalized().orthogonal()
		var nb := (d + after).normalized().orthogonal()
		var flow2 := flow + a.distance_to(b)
		var quad := [[a + na * half, 0.0, flow], [a - na * half, 1.0, flow], [b + nb * half, 0.0, flow2], [b - nb * half, 1.0, flow2]]
		for q: int in [0, 1, 2, 1, 3, 2]:
			var v: Array = quad[q]
			var p: Vector2 = v[0]
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(Vector3(p.x, WATER_Y, p.y))
		flow = flow2
	return st.commit()
