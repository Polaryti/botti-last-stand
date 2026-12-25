class_name MapPanel
extends Control
## The map of the land you are on, for the map screen and the minimap.
##
## The land is painted once (Bake), from the land itself: each map's own ground colours
## (Terrain.map_colour), lit from the north-west so hills and hollows stand out, with its woods (from
## where its trees stand), Selvaria's thickets, its water and a pale line along every shore. Over that,
## drawn fresh and crisp at any size: roads, buildings, landmarks, the night's goals, names and players.
## Names are placed so that none covers another (_place_label): the most useful first, and a name with no
## room is left out rather than drawn over another.
##
## Full (the map screen) shows all the land. With `follow` (the minimap, Hud) it shows `span` metres
## round you and keeps your arrow in the middle; north is always up, as on the map screen.

signal selected(at: Vector3)
var targeting := false
var selected_spot := Vector3.ZERO
var target_radius := CommanderKit.BARRAGE_RADIUS
var world: World
var follow := false
var span := 90.0 # with follow: metres from one side to the other
var legend := false # a key to the marks, in a corner (the map screen)
var key_face: Control = null: # or on a sheet of its own beside the map, where the screen is wide enough
	set(face):
		key_face = face
		face.custom_minimum_size.x = key_width(key_rows()) + 16.0
		face.draw.connect(func() -> void:
			pen = face
			_draw_legend(key_rows(), face.size.y)
			pen = self)

var pen: CanvasItem = self # the sheet being drawn: this one, or the minimap's land
var _land: Control
var _land_view := Rect2() # what the land's sheet shows
var _land_ppm := 0.0
var _land_left := 0.0
var _t := 0.0
var _redraw := 0.0
var _view := Rect2() # the part of the land shown, in metres (x, z)
var _ppm := 1.0 # pixels a metre
var _taken: Array[Rect2] = [] # this frame: where marks and names already are
var _sizes := {} # (text, font size) -> its drawn width
var _bake: Bake # the painting this panel asked for, waited on as it goes (_exit_tree)

const PALETTE_NIGHT := {"tint": Color(0.62, 0.68, 0.78), "lift": 1.32, "water": Color(0.16, 0.3, 0.44), "deep": Color(0.07, 0.14, 0.26), "foam": Color(0.68, 0.8, 0.84), "road": Color(0.78, 0.68, 0.5), "void": Color(0.06, 0.04, 0.12)}
## The lands beyond the Mists are drawn in their twilight.
const PALETTE_TWILIGHT := {"tint": Color(0.72, 0.6, 0.82), "lift": 1.3, "water": Color(0.32, 0.42, 0.66), "deep": Color(0.16, 0.2, 0.4), "foam": Color(0.8, 0.76, 0.92), "road": Color(0.9, 0.66, 0.44), "void": Color(0.06, 0.04, 0.12)}
## Astravale's pale floors, under its bright star, are kept from burning white.
const PALETTE_STAR := {"tint": Color(0.96, 0.92, 0.82), "lift": 0.92, "water": Color(0.3, 0.6, 0.82), "deep": Color(0.14, 0.34, 0.62), "foam": Color(0.94, 0.97, 1.0), "road": Color(0.95, 0.84, 0.6), "void": Color(0.1, 0.2, 0.33)}
const LIGHT := Vector3(-0.55, 0.8, -0.55) # from the north-west and above, as maps are lit
const TREE_CROWN := 3.2 # metres: how far round each tree its crown darkens the map
const PAPER := Color(0.06, 0.07, 0.09)
const INK := Color(0.9, 0.87, 0.78) # names
const REGION_INK := Color(0.82, 0.88, 0.72, 0.62) # the names of the parts of the land
const LODGE := Color(0.78, 0.66, 0.5)
const MINI_FPS := 30.0 # the minimap is drawn again this often
const MINI_CORNER := 14
## Its land (the painting, roads, roofs, a land's own ground) is a sheet of its own under the marks, MARGIN metres
## wider than what is shown each way, that slides as you walk: it is drawn again when you near its edge, and every
## LAND_EVERY for what may have changed on it. Nine tenths of what the minimap cost was drawing it each time (LL-129).
const MARGIN := 24.0
const LAND_EVERY := 0.25

static var _bakes := {}


## The painted land of one map, worked out on a worker thread (_paint) so that it never stalls a frame.
class Bake extends RefCounted:
	var terrain: Terrain # (held only while it is painted)
	var task := -1
	var side := 256
	var mpp := 1.0 # metres a pixel
	var half := 0.0
	var img: Image
	var tex: ImageTexture
	var row := 0
	var done := false # (painted; its picture is made from the main thread, ready_now)
	var lowest := 0.0
	var span := 1.0
	var contour := 2.0
	var palette: Dictionary
	var canopy := PackedFloat32Array() # 0 to 1 a pixel: how much tree crown covers it
	var cover := PackedFloat32Array() # Selvaria: how deep in a thicket
	var flood: Image # where a tide comes and goes: how deep it is at its highest, in the picture's alpha
	var flood_tex: ImageTexture
	var wet := PackedByteArray() # 1 water, 2 nothing (the Mists' void), 0 land


static func bake_of(w: World) -> Bake:
	var key := "%s %d %d %d" % [w.map_id, w.mode, int(w.terrain.half_extent), w.tree_spots.size()]
	if _bakes.has(key):
		return _bakes[key]
	var b := Bake.new()
	_bakes[key] = b
	var t := w.terrain
	b.half = float(t.half_extent)
	b.side = clampi(int(b.half * 2.0 / 0.85), 224, 420)
	b.mpp = b.half * 2.0 / b.side
	b.palette = PALETTE_STAR if w.map_id == "astravale" else PALETTE_TWILIGHT if w.map_id in SpawnRules.MESENLLA else PALETTE_NIGHT
	b.img = Image.create(b.side, b.side, false, Image.FORMAT_RGBA8)
	if not t.coast.is_empty() or not t.isle.is_empty():
		b.flood = Image.create(b.side, b.side, false, Image.FORMAT_RGBA8)
	# How high the land runs (above any sea), for its relief and its contour lines.
	var lo := INF
	var hi := -INF
	var sea := 0.0 if t.has_islands() else Terrain.ISLE_SEA_Y if not t.isle.is_empty() else -INF
	for k in range(0, t.visual.size(), 7):
		var h := t.visual[k]
		if h > sea:
			lo = minf(lo, h)
			hi = maxf(hi, h)
	b.lowest = lo if lo < INF else 0.0
	b.span = maxf(1.0, hi - b.lowest)
	for step: float in [1.0, 2.0, 4.0, 5.0, 10.0, 20.0]:
		b.contour = step
		if b.span / step <= 14.0:
			break
	b.canopy.resize(b.side * b.side)
	b.cover.resize(b.side * b.side)
	b.wet.resize(b.side * b.side)
	for at: Vector3 in w.tree_spots:
		_splat(b, b.canopy, at.x, at.z, TREE_CROWN)
	for th: Vector3 in w.thickets:
		_splat(b, b.cover, th.x, th.y, th.z)
	b.terrain = t
	b.task = WorkerThreadPool.add_task(_paint.bind(b), false, "map")
	return b


## On the worker thread: the whole land. (The land does not change once built, and the bake holds it.)
static func _paint(b: Bake) -> void:
	step(b, b.terrain)


## Whether the land is painted, its picture made the first time it is found so (on the main thread).
static func ready_now(b: Bake, wait := false) -> bool:
	if b.tex:
		return true
	if b.task < 0 or not (wait or WorkerThreadPool.is_task_completed(b.task)):
		return false
	WorkerThreadPool.wait_for_task_completion(b.task)
	b.task = -1
	b.terrain = null
	b.tex = ImageTexture.create_from_image(b.img)
	if b.flood:
		b.flood_tex = ImageTexture.create_from_image(b.flood)
	return true


## A soft round mark into a layer: full in the middle, fading at the edge.
static func _splat(b: Bake, layer: PackedFloat32Array, x: float, z: float, radius: float) -> void:
	var cx := (x + b.half) / b.mpp
	var cz := (z + b.half) / b.mpp
	var r := maxf(radius / b.mpp, 1.0)
	for py in range(maxi(0, int(cz - r)), mini(b.side, int(cz + r) + 1)):
		for px in range(maxi(0, int(cx - r)), mini(b.side, int(cx + r) + 1)):
			var d := Vector2(px + 0.5 - cx, py + 0.5 - cz).length() / r
			if d < 1.0:
				var k := py * b.side + px
				layer[k] = maxf(layer[k], clampf((1.0 - d) * 2.2, 0.0, 1.0))


## Paints the land, row by row.
static func step(b: Bake, t: Terrain) -> void:
	var pal := b.palette
	var light := LIGHT.normalized()
	while b.row < b.side:
		var py := b.row
		var wz := (py + 0.5) * b.mpp - b.half
		for px in b.side:
			var wx := (px + 0.5) * b.mpp - b.half
			var k := py * b.side + px
			var h := t.ground_height(wx, wz)
			var hx := t.ground_height(wx + b.mpp, wz)
			var hz := t.ground_height(wx, wz + b.mpp)
			var col := Color(0, 0, 0, 0) # (clear until something colours it)
			if t.has_islands() and h < 0.0:
				b.wet[k] = 2
				b.img.set_pixel(px, py, pal["void"])
				continue
			var water := false
			var depth := 0.0
			var top := t.water_top(wx, wz)
			if top > h + 0.05:
				water = true
				depth = top - h
			elif not t.river.is_empty() and h < Terrain.WATER_Y and t.by_river(wx, wz):
				water = true
				depth = Terrain.WATER_Y - h
			elif not t.coast.is_empty() and h < MistTide.HIGH_Y:
				if t.open_sea(wx, wz):
					water = true
					depth = MistTide.HIGH_Y - h
				else:
					# The flats the Mist Tide covers and uncovers, in sand.
					col = Color(0.48, 0.46, 0.38).lerp(Color(0.3, 0.36, 0.35), clampf((MistTide.HIGH_Y - h) / 2.0, 0.0, 1.0))
			elif not t.isle.is_empty() and h < Terrain.ISLE_SEA_Y:
				water = true
				depth = Terrain.ISLE_SEA_Y - h
			if b.flood and not water:
				var over := (MistTide.HIGH_Y if not t.coast.is_empty() else Terrain.ISLE_SEA_Y + FontaRites.TIDE_RISE) - h
				if over > 0.0:
					b.flood.set_pixel(px, py, Color(pal["water"].lerp(pal["deep"], 0.35), clampf(over / 0.7, 0.0, 1.0)))
			if water:
				b.wet[k] = 1
				col = (pal["water"] as Color).lerp(pal["deep"], clampf(depth / 4.0, 0.0, 1.0))
				b.img.set_pixel(px, py, col)
				continue
			var gx := (hx - h) / b.mpp
			var gz := (hz - h) / b.mpp
			if col == Color(0, 0, 0, 0):
				col = t.map_colour(wx, wz, h, Vector2(gx, gz).length())
				if not t.isle.is_empty() and h < Terrain.ISLE_SEA_Y + 0.9:
					col = Color(0.5, 0.45, 0.33) # the beach
			# Moonlit, so brighter than the ground looks at night, and a little cooler; higher ground paler.
			col = Color(col.r * pal["lift"], col.g * pal["lift"], col.b * pal["lift"]).lerp(pal["tint"], 0.1)
			col = col.lightened(clampf((h - b.lowest) / b.span, 0.0, 1.0) * 0.12)
			# The woods: crowns darken and green the ground under them.
			var crown := b.canopy[k]
			if crown > 0.0:
				col = col.lerp(col.darkened(0.42).lerp(Color(0.07, 0.17, 0.09), 0.3), crown * 0.7)
			var deep := b.cover[k]
			if deep > 0.0:
				col = col.lerp(Color(0.04, 0.1, 0.05), deep * 0.55)
				if deep > 0.35 and (px + py * 2) % 4 == 0:
					col = col.darkened(0.3)
			# Relief: lit from the north-west.
			var n := Vector3(-gx, 1.0, -gz).normalized()
			col = col * clampf(0.35 + 0.8 * n.dot(light) / light.y, 0.58, 1.2) # (a cliff is a dark line or a pale one, not black or white)
			col.a = 1.0
			# Contour lines.
			var level := floorf((h - b.lowest) / b.contour)
			if level != floorf((hx - b.lowest) / b.contour) or level != floorf((hz - b.lowest) / b.contour):
				col = col.darkened(0.16)
			b.img.set_pixel(px, py, col)
		b.row += 1
	_shores(b)
	b.done = true


## A pale line of foam along every shore, and the land's edge darkened beside it.
static func _shores(b: Bake) -> void:
	var foam: Color = b.palette["foam"]
	for py in range(1, b.side - 1):
		for px in range(1, b.side - 1):
			var k := py * b.side + px
			var me := b.wet[k]
			var near_land := false
			var near_water := false
			for o: int in [k - 1, k + 1, k - b.side, k + b.side]:
				near_land = near_land or b.wet[o] == 0
				near_water = near_water or b.wet[o] == 1
			if me == 1 and near_land:
				b.img.set_pixel(px, py, b.img.get_pixel(px, py).lerp(foam, 0.6))
			elif me == 0 and near_water:
				b.img.set_pixel(px, py, b.img.get_pixel(px, py).darkened(0.25))


## The painted land, finished now if it is not yet (the map screen cannot wait for it).
static func texture_of(w: World) -> ImageTexture:
	var b := bake_of(w)
	ready_now(b, true)
	return b.tex


func _ready() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if follow:
		var cut := ShaderMaterial.new()
		cut.shader = preload("res://assets/shaders/minimap.gdshader")
		cut.set_shader_parameter("radius", float(MINI_CORNER))
		material = cut
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_land = Control.new()
		_land.name = "Land"
		_land.show_behind_parent = true
		_land.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_land.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_land.material = cut.duplicate()
		_land.draw.connect(_draw_land_sheet)
		add_child(_land)
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	if world == null or not is_instance_valid(world):
		return
	_bake = bake_of(world)
	if not ready_now(_bake):
		return
	_redraw -= delta
	if not follow or _redraw <= 0.0:
		_redraw = 1.0 / MINI_FPS
		queue_redraw()
		if key_face:
			key_face.queue_redraw()


## A painting still under way is waited for as the panel goes (leaving a match, quitting): a worker
## thread must not be left painting a land that is being freed.
func _exit_tree() -> void:
	if _bake and _bake.task >= 0:
		ready_now(_bake, true)


func _to_map(x: float, z: float) -> Vector2:
	return (Vector2(x, z) - _view.position) * _ppm


## A place of the world, on the panel (LandRule.draw_map).
func spot(at: Vector3) -> Vector2:
	return _to_map(at.x, at.z)


func _from_map(at: Vector2) -> Vector3:
	var p := at / _ppm + _view.position
	return Vector3(p.x, 0.0, p.y)


func _place_view() -> void:
	var half := float(world.terrain.half_extent)
	if follow and world.player:
		var me := world.player.global_position
		if world.astra_war and world.astra_war.phase == AstraWar.Phase.FLIGHT:
			# From the flagship: the whole land, and the ship going round it.
			_view = Rect2(-half * 1.42, -half * 1.42, half * 2.84, half * 2.84)
		else:
			_view = Rect2(Vector2(me.x, me.z) - Vector2.ONE * span * 0.5, Vector2.ONE * span)
	else:
		_view = Rect2(-half, -half, half * 2.0, half * 2.0)
	_ppm = size.x / _view.size.x


func _draw() -> void:
	if world == null or not is_instance_valid(world) or size.x < 8.0:
		return
	var b := bake_of(world)
	if not ready_now(b, not follow):
		return
	_place_view()
	_taken.clear()
	if material:
		(material as ShaderMaterial).set_shader_parameter("box", size)
	var whole := Rect2(Vector2.ZERO, size)
	if follow:
		_slide_land()
	else:
		_draw_ground(b)
	if follow: # (its letter keeps its place: nothing is written under it)
		_reserve(Vector2(size.x * 0.5, 10.0), 10.0)
	_draw_features()
	_draw_stronghold()
	if targeting:
		var point := _to_map(selected_spot.x, selected_spot.z)
		var radius := target_radius * _ppm
		Ink.circle(pen, point, radius, Color(1.0, 0.5, 0.15, 0.2))
		Ink.arc(pen, point, radius, 0.0, TAU, 48, UiTheme.EMBER, 3.0, true)
	_draw_storms()
	_draw_selvaria()
	_draw_campanara()
	_draw_astravale()
	if world.land:
		world.land.draw_map(self)
	_draw_goals()
	_draw_players()
	_draw_names()
	if follow:
		_draw_mini_frame()
	else:
		_draw_compass(Vector2(size.x - 30.0, 34.0))
		Ink.rect(pen, whole, UiTheme.STEEL, false, 2.0)
		if legend and key_face == null:
			_draw_legend(key_rows(), size.y)


## Puts the minimap's land under the marks, where the view is now, and asks for it again when it is due.
func _slide_land() -> void:
	_land_left -= 1.0 / MINI_FPS
	if _land_left <= 0.0 or _land_ppm != _ppm or not _land_view.encloses(_view) or (world.land and world.land.map_moves()):
		_land_left = LAND_EVERY
		_land_view = _view.grow(MARGIN)
		_land_ppm = _ppm
		_land.queue_redraw()
	_land.size = _land_view.size * _ppm
	_land.position = (_land_view.position - _view.position) * _ppm
	var cut := _land.material as ShaderMaterial
	cut.set_shader_parameter("box", size)
	cut.set_shader_parameter("shift", _land.position)


func _draw_land_sheet() -> void:
	if world == null or not is_instance_valid(world) or _land_ppm <= 0.0 or not ready_now(bake_of(world)):
		return
	var view := _view
	_view = _land_view
	pen = _land
	_draw_ground(bake_of(world))
	pen = self
	_view = view


## The land under `_view`, and what stands on it for good.
func _draw_ground(b: Bake) -> void:
	pen.draw_rect(Rect2(Vector2.ZERO, _view.size * _ppm), b.palette["deep"] if not world.terrain.isle.is_empty() else PAPER)
	# The land: the part of the painting under the view.
	var land := Rect2(-b.half, -b.half, b.half * 2.0, b.half * 2.0).intersection(_view)
	if land.has_area():
		var src := Rect2((land.position + Vector2.ONE * b.half) / b.mpp, land.size / b.mpp)
		pen.draw_texture_rect_region(b.tex, Rect2(_to_map(land.position.x, land.position.y), land.size * _ppm), src)
		if b.flood_tex:
			var high := _tide()
			if high > 0.02:
				pen.draw_texture_rect_region(b.flood_tex, Rect2(_to_map(land.position.x, land.position.y), land.size * _ppm), src, Color(1, 1, 1, high * 0.92))
	_draw_roads(b)
	_draw_buildings()
	if world.land:
		world.land.draw_land(self)
	_draw_astra_land()


## How far in the sea is, 0 to 1, where there is a tide (Port Vael's flats, the islands' beaches).
func _tide() -> float:
	if world.tide:
		return clampf(inverse_lerp(MistTide.LOW_Y, MistTide.HIGH_Y, world.tide.level), 0.0, 1.0)
	if world.isle_sea:
		return clampf((world.isle_sea.level - Terrain.ISLE_SEA_Y) / FontaRites.TIDE_RISE, 0.0, 1.0)
	return 0.0


## What there is to go to, or to keep away from, just now, whatever the map: [place, icon, colour, name, and
## whether the minimap points the way to it from its edge]. The marks a war or a hunt draws for itself
## (Selvaria, Campanara, Astravale) are not here.
func _goals() -> Array:
	var out := []
	var me := world.player.global_position if world.player else Vector3.ZERO
	for z: Zombie in world.zombies:
		if z.is_alive() and not z.dormant and (z.is_boss() or z.is_miniboss()) and (z._sees or z.hp < z.max_hp): # (one still waiting is not given away)
			out.append([z.position, "skull", BOSS, z.display_name(), z.is_boss()])
	var rites := world.fonta_rites
	if rites:
		var awake := rites._altar_at(rites.altar_god) if rites.altar_god > 0 else Vector3.INF
		if awake != Vector3.INF:
			out.append([awake, "hand", ALTAR, "Altar awake: hold it", true])
		if not rites.door_open and rites.lit > 0: # (someone has begun: the braziers still to light)
			for i in rites._braziers.size():
				if rites.lit & (1 << i) == 0:
					out.append([rites._braziers[i]["at"], "torch", ALTAR, "Brazier to light", false])
	if world.tide:
		var dry := world.tide.salvage().filter(func(c: Dictionary) -> bool: return world.tide.salvage_open(c))
		for c: Dictionary in dry:
			out.append([c["at"], "anchor", SALVAGE, "Wreck chest", false])
	if world.fort:
		for g: Dictionary in world.fort.gates:
			if not g["closed"]:
				out.append([g["at"], "", Color(1.0, 0.3, 0.22), "", true])
	if world.portals and not world.mist_storms.is_empty():
		# A storm on your island: the way out of it.
		var here := world.portals.island_of(me)
		var best := INF
		var way := Vector3.INF
		for link: Dictionary in world.portals.links:
			if link["open"]:
				for end: String in ["a", "b"]:
					var d := (link[end] as Vector3).distance_to(me)
					if d < best and (here < 0 or int(link["i" + end]) == here):
						best = d
						way = link[end]
		if way != Vector3.INF:
			out.append([way, "waygate", PORTAL, "", true])
	return out


const BOSS := Color(0.95, 0.24, 0.2)
const ALTAR := Color(0.86, 0.66, 1.0)
const SALVAGE := Color(0.98, 0.8, 0.4)
const PORTAL := Color(0.72, 0.5, 1.0)


func _draw_goals() -> void:
	var r := _icon_r()
	for g: Array in _goals():
		var at := Vector2((g[0] as Vector3).x, (g[0] as Vector3).z)
		if follow and not _view.grow(-r / _ppm).has_point(at):
			if g[4]:
				_edge_arrow(at, g[2])
			continue
		if g[1] == "":
			continue # (drawn with the stronghold)
		var p := _to_map(at.x, at.y)
		_token(p, r, g[1], g[2], g[4])
		if not follow and g[3] != "":
			_place_label(g[3], p, clampi(int(size.x / 46.0), 12, 16), (g[2] as Color).lightened(0.25), false, r + 4.0)
	# Friends beyond the minimap's edge.
	if follow:
		for t in world.players:
			if t is Avatar and not t.dead and not Net.is_foe((t as Avatar).peer):
				var at := Vector2(t.global_position.x, t.global_position.z)
				if not _view.has_point(at):
					_edge_arrow(at, Net.team_colour((t as Avatar).team))


## A mark that means one thing everywhere: a disc in its colour with its sign on it, breathing if it calls you.
func _token(p: Vector2, r: float, icon: String, col: Color, calls := false) -> void:
	if calls:
		Ink.circle(pen, p, r * (1.5 + 0.25 * sin(_t * 4.0)), Color(col, 0.22))
	Ink.circle(pen, p, r + 1.5, Color(0.04, 0.04, 0.06))
	Ink.circle(pen, p, r, col)
	pen.draw_texture_rect(Icons.glyph(icon), Rect2(p - Vector2.ONE * r * 0.75, Vector2.ONE * r * 1.5), false, Color(0.06, 0.05, 0.08))
	_reserve(p, r + 1.5)


## Roads and paths: a dark edge, then the pale track, as wide as they are (never thinner than a line).
func _draw_roads(b: Bake) -> void:
	var width := clampf(2.6 * _ppm, 1.6, 5.0)
	var shown := _view.grow(10.0)
	for road: Array in world.map_roads:
		var pts := PackedVector2Array()
		var near := false
		for p: Vector2 in road:
			pts.append(_to_map(p.x, p.y))
			near = near or shown.has_point(p)
		if pts.size() < 2 or not near and follow:
			continue
		Ink.polyline(pen, pts, Color(0.05, 0.05, 0.06, 0.55), width + 2.0, true)
		Ink.polyline(pen, pts, b.palette["road"], width, true)


## Houses, halls and lodges: their roofs, seen from above.
func _draw_buildings() -> void:
	for r: Rect2 in world.indoors:
		if follow and not _view.grow(4.0).intersects(r):
			continue
		var at := _to_map(r.position.x, r.position.y)
		var box := Rect2(at, (r.size * _ppm).max(Vector2(3, 3)))
		pen.draw_rect(box, Color(0.62, 0.55, 0.45))
		Ink.rect(pen, box, Color(0.12, 0.1, 0.09), false, 1.0)


func _draw_storms() -> void:
	var font := UiTheme.bold_font()
	for storm: MistStorm in world.mist_storms:
		var rounds: Array[Vector3] = [] # x, z and reach of each round of land the storm covers
		if storm.zone_radius > 0.0:
			rounds.append(Vector3(storm.zone_at.x, storm.zone_at.z, storm.zone_radius))
		elif storm.finale:
			for index in range(1, MapIslands.ISLANDS.size()):
				rounds.append(Vector3(MapIslands.ISLANDS[index].x, MapIslands.ISLANDS[index].y, MapIslands.ISLANDS[index].z))
		else:
			rounds.append(Vector3(MapIslands.ISLANDS[storm.island].x, MapIslands.ISLANDS[storm.island].y, MapIslands.ISLANDS[storm.island].z))
		for land in rounds:
			var centre := _to_map(land.x, land.y)
			var radius := land.z * _ppm
			Ink.circle(pen, centre, radius, Color(0.65, 0.3, 0.9, 0.3))
			Ink.arc(pen, centre, radius, 0, TAU, 48, Color(0.85, 0.55, 1), 3)
			if not storm.finale and not follow:
				_place_label("MIST STORM", centre + Vector2(0, 24), 14, Color(0.95, 0.7, 1), true)
		if storm.finale and not follow:
			pen.draw_string(font, Vector2(12, 24), Lingo.say("MIST STORMS: ALL OUTER ISLANDS"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.7, 1))
	if world.portals:
		for link: Dictionary in world.portals.links:
			if link["open"]:
				var pa := _to_map((link["a"] as Vector3).x, (link["a"] as Vector3).z)
				var pb := _to_map((link["b"] as Vector3).x, (link["b"] as Vector3).z)
				pen.draw_line(pa, pb, Color(0.66, 0.42, 1.0, 0.35), 2.0)
				Ink.circle(pen, pa, 4.0, Color(0.66, 0.42, 1.0))
				Ink.circle(pen, pb, 4.0, Color(0.66, 0.42, 1.0))
	if world.fog:
		Ink.arc(pen, _to_map(world.fog.centre.x, world.fog.centre.y), world.fog.radius * _ppm, 0.0, TAU, 72, Color(UiTheme.MIST, 0.9), 3.0, true)


## Selvaria: the Heart Oak, the Trophy Hall's gate and the five lodges, the lit one burning.
func _draw_selvaria() -> void:
	var r := _icon_r()
	if world.heart_oak_at != Vector3.INF:
		var p := _to_map(world.heart_oak_at.x, world.heart_oak_at.z)
		_oak_icon(p, r * 1.25)
		_reserve(p, r * 1.25)
	if world.selva_hall:
		var p := _to_map(world.selva_hall.gate_at.origin.x, world.selva_hall.gate_at.origin.z)
		_gate_icon(p, r, world.selva_hall.open)
		_reserve(p, r)
	var hunt := world.selva_hunt
	var lit := hunt.lit_lodge() if hunt else {}
	for s: Dictionary in world.sanctuary_spots:
		var at: Vector3 = s["at"]
		var p := _to_map(at.x, at.z)
		var burning := not lit.is_empty() and int(lit["lodge"]) == int(s["lodge"])
		if burning:
			var pulse := 0.5 + 0.5 * sin(_t * 3.0)
			var glow := SelvaHunt.LODGE_COLOUR if hunt.kindled() else UiTheme.EMBER
			Ink.circle(pen, p, r * (2.0 + pulse * 0.6), Color(glow, 0.16 + 0.1 * pulse))
			Ink.arc(pen, p, r * (2.0 + pulse * 0.6), 0.0, TAU, 32, Color(glow, 0.7), 2.0, true)
		_lodge_icon(p, r, burning, hunt != null and hunt.kindled())
		_reserve(p, r)
		if follow and burning and not _view.has_point(Vector2(at.x, at.z)):
			_edge_arrow(Vector2(at.x, at.z), SelvaHunt.LODGE_COLOUR if hunt.kindled() else UiTheme.EMBER)


## Campanara: the five bells (red while silent, gold while ringing, a ring round the one being rung),
## the Carillon, the bell-lifts, the Boarding Stage and Vespers where it is now; on the minimap, the
## way to the nearest silent bell at its edge.
func _draw_campanara() -> void:
	var war := world.campana_war
	if war == null:
		return
	var r := _icon_r()
	var fs := 11 if follow else clampi(int(size.x / 48.0), 12, 16)
	for lift: Dictionary in world.campana_lifts:
		var at: Vector3 = lift["foot"]
		var p := _to_map(at.x, at.z)
		if not _on_it(p):
			continue
		_lift_icon(p, r * 0.8)
		_reserve(p, r * 0.8)
		if not follow:
			_place_label("Lift", p, fs - 2, Color(0.75, 0.88, 1.0), false, r * 0.8 + 2.0)
	if not world.carillon.is_empty():
		var at: Vector3 = world.carillon["at"]
		var p := _to_map(at.x, at.z)
		pen.draw_rect(Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), Color(0.06, 0.05, 0.04))
		pen.draw_rect(Rect2(p - Vector2.ONE * (r - 2.0), Vector2.ONE * (r - 2.0) * 2.0), CampanaWar.BRASS.darkened(0.2))
		Ink.circle(pen, p, r * 0.55, Color(0.98, 0.9, 0.66))
		_reserve(p, r)
	if not world.campana_sanctuary.is_empty():
		var at: Vector3 = world.campana_sanctuary["at"]
		var p := _to_map(at.x, at.z)
		Ink.circle(pen, p, r * 0.85, Color(0.05, 0.08, 0.06))
		pen.draw_texture_rect(Icons.glyph("heart"), Rect2(p - Vector2.ONE * r * 0.7, Vector2.ONE * r * 1.4), false, EffectText.COLORS["heal"])
		_reserve(p, r * 0.85)
		if not follow:
			_place_label("Sanctuary", p, fs - 2, EffectText.COLORS["heal"], false, r + 2.0)
	# The ferries' two stops (the cove's beach and the Boarding Stage), pulsing while a ferry waits.
	var clock := war.ship_clock()
	for stop: String in ["cove", "stage"]:
		var at: Vector3 = CampanaWar.COVE_HOVER if stop == "cove" else world.campana_stage.origin
		if at == Vector3.ZERO:
			continue
		var p := _to_map(at.x, at.z)
		if not _on_it(p):
			continue
		if float(war.next_boarding(stop, clock)[0]) <= 0.0:
			Ink.circle(pen, p, r * (1.6 + 0.3 * sin(_t * 4.0)), Color(0.62, 0.82, 1.0, 0.25))
		Ink.circle(pen, p, r + 1.5, Color(0.03, 0.04, 0.06))
		Ink.circle(pen, p, r, Color(0.62, 0.82, 1.0))
		pen.draw_texture_rect(Icons.glyph("anchor"), Rect2(p - Vector2.ONE * r * 0.75, Vector2.ONE * r * 1.5), false, Color(0.04, 0.06, 0.1))
		_reserve(p, r)
		if not follow:
			_place_label("Airships board (beach)" if stop == "cove" else "Boarding Stage", p, fs - 2, Color(0.75, 0.88, 1.0), false, r + 2.0)
	for ferry: Airship in war.ferries:
		if not ferry.visible:
			continue
		var at := ferry.global_position
		var p := _to_map(at.x, at.z)
		if not _on_it(p, 24.0):
			continue
		var fwd := Vector2(ferry.global_basis.z.x, ferry.global_basis.z.z).normalized()
		var side := fwd.orthogonal()
		var hull := PackedVector2Array([p + fwd * r * 1.6, p + side * r * 0.6, p - fwd * r * 1.3 + side * r * 0.5, p - fwd * r * 1.3 - side * r * 0.5, p - side * r * 0.6])
		Ink.colored_polygon(pen, hull, Color(0.7, 0.82, 1.0))
		Ink.polyline(pen, hull + PackedVector2Array([hull[0]]), Color(0.05, 0.06, 0.1), 1.5, true)
		if not follow:
			_place_label(ferry.title, p, fs - 2, Color(0.75, 0.88, 1.0), false, r + 2.0)
	var me := world.player
	var nearest := -1
	var best := INF
	for i in CampanaWar.TOWERS:
		var t := war.tower(i)
		var at: Vector3 = t["rope_at"]
		var p := _to_map(at.x, at.z)
		var silent := not war.ringing[i]
		var cut := war.ringing[i] and war.progress[i] > 0.0
		if (silent or cut) and me:
			var d := me.global_position.distance_to(at) - (1000.0 if cut else 0.0)
			if d < best:
				best = d
				nearest = i
		if not _on_it(p):
			continue
		_bell_icon(p, r * 1.15, silent or cut, war.progress[i])
		_reserve(p, r * 1.15)
		if not follow:
			_place_label(str(CampanaWar.TOWER_NAMES[i]), p, fs, Color(1.0, 0.5, 0.42) if silent else CampanaWar.BRASS, false, r * 1.15 + 2.0)
	if follow and nearest >= 0:
		var at: Vector3 = war.tower(nearest)["rope_at"]
		if not _view.has_point(Vector2(at.x, at.z)):
			_edge_arrow(Vector2(at.x, at.z), Color(1.0, 0.36, 0.28))


## Astravale: whose each region is (a ring round it in the colour of whoever holds it, turning while it is
## attacked), the bridges, bright while they are lit, the ward-stones still standing, the standards with
## how far each is raised, and the flagship while it flies; on the minimap, the way to what matters most.
func _draw_astra_land() -> void:
	var war := world.astra_war
	if war == null:
		return
	for b: LightBridge in world.light_bridges:
		var pa := _to_map(b.deck["a"].x, b.deck["a"].y)
		var pb := _to_map(b.deck["b"].x, b.deck["b"].y)
		var wide := maxf(AstraLand.BRIDGE_HALF * 2.0 * _ppm, 3.0)
		if b.lit:
			pen.draw_line(pa, pb, Color(0.12, 0.1, 0.08), wide + 2.5, true)
			pen.draw_line(pa, pb, Color(0.93, 0.86, 0.72), wide, true)
		else:
			Ink.dashed_line(pen, pa, pb, Color(0.8, 0.78, 0.7, 0.45), 1.5, 6.0)
	for i in war.land.count:
		if follow and not _plate_shown(i):
			continue
		var ring := _plate(i)
		var col := AstraHud.colour(war, i)
		var open := war.owned[i] or war.reachable(i)
		if not open:
			Ink.colored_polygon(pen, ring, Color(0.04, 0.05, 0.12, 0.5))
		if war.strike == i:
			continue # (it beats: _draw_astravale)
		if war.owned[i]:
			Ink.colored_polygon(pen, ring, Color(col, 0.13))
		Ink.polyline(pen, ring, Color(col, 0.95 if open else 0.3), 3.0 if war.owned[i] else 2.0, true)


func _plate_shown(i: int) -> bool:
	var land := world.astra_war.land.regions[i]
	return _view.grow(land.z * 1.3).has_point(Vector2(land.x, land.y))


## A region's own rim, a little in, on the panel.
func _plate(i: int) -> PackedVector2Array:
	var plan := world.astra_war.land
	var c := _to_map(plan.regions[i].x, plan.regions[i].y)
	var edge := PackedVector2Array()
	for k in 49:
		var a := TAU * (k % 48) / 48.0
		edge.append(c + Vector2(cos(a), sin(a)) * (plan.rim(i, a) - 1.6) * _ppm)
	return edge


## Endins: the half of it where it is night lies dark, and the line of the day goes round, gold (InnerSun).
func _draw_night() -> void:
	var sun := world.inner_sun
	if sun.how == InnerSun.OPEN:
		return
	var c := _to_map(0, 0)
	var r := EndinsLand.EDGE * _ppm
	var dark := PackedVector2Array()
	var from := 0.0 if sun.how == InnerSun.SHUT else sun.bearing + PI * 0.5
	for k in 33:
		var a := from + (TAU if sun.how == InnerSun.SHUT else PI) * k / 32.0
		var p := _to_map(sin(a) * EndinsLand.EDGE, cos(a) * EndinsLand.EDGE)
		dark.append(p if not follow else c + (p - c).limit_length(r))
	Ink.colored_polygon(pen, dark, Color(0.03, 0.05, 0.17, 0.52))
	if sun.how == InnerSun.HALF:
		Ink.polyline(pen, PackedVector2Array([dark[0], dark[32]]), Color(1.0, 0.8, 0.4, 0.85), 2.0, true)
	for b in sun.beams:
		var at: Vector3 = b["at"]
		Ink.circle(pen, _to_map(at.x, at.z), float(b["reach"]) * _ppm, Color(1.0, 0.85, 0.5, 0.6))


func _draw_astravale() -> void:
	var war := world.astra_war
	if war == null:
		return
	if world.inner_sun:
		_draw_night()
	var r := _icon_r()
	var fs := 11 if follow else clampi(int(size.x / 44.0), 12, 17)
	if war.strike >= 0 and (not follow or _plate_shown(war.strike)):
		var struck := _plate(war.strike)
		Ink.colored_polygon(pen, struck, Color(1.0, 0.45, 0.2, 0.14 + 0.1 * sin(_t * 5.0)))
		Ink.polyline(pen, struck, Color(1.0, 0.6, 0.25, 0.65 + 0.35 * sin(_t * 5.0)), 4.0, true)
	var aloft := follow and war.phase == AstraWar.Phase.FLIGHT # (small on the minimap: the regions and the ship, no more)
	for i in war.land.count:
		if aloft and i not in war.land.landfall:
			continue
		if i == war.land.capital and not war.open():
			if not follow:
				_place_label(war.land.short[i], _to_map(0, 0), fs, Color(0.85, 0.84, 0.8, 0.85), true)
			continue
		var at := war.standard_at(i)
		var p := _to_map(at.x, at.z)
		var col := AstraHud.colour(war, i)
		if i != war.land.capital and not war.owned[i] and not aloft:
			for k in 3:
				if war.broken[i] & (1 << k) == 0:
					var ward := war.ward_at(i, k)
					var q := _to_map(ward.x, ward.z)
					if not _on_it(q):
						continue
					_ward_icon(q, r * 0.7)
					_reserve(q, r * 0.7)
		if not _on_it(p):
			continue
		Ink.circle(pen, p, r + 2.0, Color(0.05, 0.04, 0.09))
		Ink.circle(pen, p, r, Color(col, 1.0 if war.owned[i] else 0.75))
		pen.draw_texture_rect(Icons.glyph(war.land.icons[i]), Rect2(p - Vector2.ONE * r * 0.75, Vector2.ONE * r * 1.5), false, Color.WHITE if war.owned[i] else Color(0.08, 0.05, 0.1))
		if war.hold[i] > 0.0 and war.hold[i] < 1.0:
			Ink.arc(pen, p, r + 3.5, -PI * 0.5, -PI * 0.5 + TAU * war.hold[i], 24, AstraHud.GOLD, 3.0, true)
		_reserve(p, r + 2.0)
		if not follow:
			_place_label(war.land.short[i], p, fs, col.lightened(0.25), false, r + 4.0)
	if war.phase == AstraWar.Phase.FLIGHT and war.flagship:
		var at := war.flagship.global_position
		var p := _to_map(at.x, at.z)
		var fwd := Vector2(war.flagship.global_basis.z.x, war.flagship.global_basis.z.z).normalized()
		var side := fwd.orthogonal()
		var hull := PackedVector2Array([p + fwd * r * 1.8, p + side * r * 0.7, p - fwd * r * 1.4 + side * r * 0.5, p - fwd * r * 1.4 - side * r * 0.5, p - side * r * 0.7])
		Ink.colored_polygon(pen, hull, Color(0.7, 0.82, 1.0))
		Ink.polyline(pen, hull + PackedVector2Array([hull[0]]), Color(0.05, 0.06, 0.1), 1.5, true)
	if follow and war.phase == AstraWar.Phase.WAR and world.player:
		# Where to go: the region struck, and the nearest thing to do for the next one.
		if war.strike >= 0:
			_edge_arrow_if_far(war.standard_at(war.strike), Color(1.0, 0.6, 0.25))
		var next := war.next_step(world.player.global_position)
		if next != Vector3.INF:
			_edge_arrow_if_far(next, AstraHud.GOLD)


func _edge_arrow_if_far(at: Vector3, col: Color) -> void:
	if not _view.has_point(Vector2(at.x, at.z)):
		_edge_arrow(Vector2(at.x, at.z), col)


## A ward-stone: a cut gem.
func _ward_icon(p: Vector2, r: float) -> void:
	var gem := PackedVector2Array([p + Vector2(0, -r * 1.25), p + Vector2(r * 0.85, 0), p + Vector2(0, r * 1.25), p + Vector2(-r * 0.85, 0)])
	Ink.colored_polygon(pen, gem, AstraHud.RED)
	Ink.colored_polygon(pen, PackedVector2Array([gem[0], gem[1], p]), AstraHud.RED.lightened(0.45))
	Ink.polyline(pen, gem + PackedVector2Array([gem[0]]), Color(0.1, 0.03, 0.08), 1.5, true)


## A bell tower's bell from above: a bell in a disc, red while silent, gold while it rings, and an arc
## for how far it is rung.
func _bell_icon(p: Vector2, r: float, silent: bool, rung: float) -> void:
	var col := Color(1.0, 0.36, 0.28) if silent else CampanaWar.BRASS
	if silent:
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		Ink.circle(pen, p, r * (1.5 + pulse * 0.4), Color(col, 0.14 + 0.1 * pulse))
	Ink.circle(pen, p, r + 1.5, Color(0.06, 0.04, 0.03))
	Ink.circle(pen, p, r, col)
	var bell := PackedVector2Array([p + Vector2(-r * 0.55, r * 0.45), p + Vector2(-r * 0.4, -r * 0.2), p + Vector2(-r * 0.2, -r * 0.55), p + Vector2(r * 0.2, -r * 0.55),
		p + Vector2(r * 0.4, -r * 0.2), p + Vector2(r * 0.55, r * 0.45)])
	Ink.colored_polygon(pen, bell, Color(0.1, 0.06, 0.04))
	Ink.circle(pen, p + Vector2(0, r * 0.6), r * 0.16, Color(0.1, 0.06, 0.04))
	if silent and rung > 0.0:
		Ink.arc(pen, p, r + 4.0, -PI * 0.5, -PI * 0.5 + TAU * rung, 24, CampanaWar.BRASS, 3.0, true)


## A bell-lift: its cage, an arrow up and an arrow down.
func _lift_icon(p: Vector2, r: float) -> void:
	pen.draw_rect(Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), Color(0.05, 0.06, 0.09))
	pen.draw_rect(Rect2(p - Vector2.ONE * (r - 1.5), Vector2.ONE * (r - 1.5) * 2.0), Color(0.45, 0.6, 0.78))
	var ink := Color(0.04, 0.05, 0.08)
	Ink.colored_polygon(pen, PackedVector2Array([p + Vector2(-r * 0.6, -r * 0.1), p + Vector2(-r * 0.25, -r * 0.7), p + Vector2(r * 0.1, -r * 0.1)]), ink)
	Ink.colored_polygon(pen, PackedVector2Array([p + Vector2(-r * 0.1, r * 0.1), p + Vector2(r * 0.25, r * 0.7), p + Vector2(r * 0.6, r * 0.1)]), ink)


func _icon_r() -> float:
	return 7.0 if follow else clampf(size.x / 70.0, 7.0, 11.0)


## A lodge from above: a pitched roof, and a flame on it when its fire is the one to run for.
func _lodge_icon(p: Vector2, r: float, burning: bool, kindled: bool) -> void:
	var roof := PackedVector2Array([p + Vector2(-r, r * 0.7), p + Vector2(-r, -r * 0.15), p + Vector2(0, -r), p + Vector2(r, -r * 0.15), p + Vector2(r, r * 0.7)])
	Ink.colored_polygon(pen, roof, LODGE.lightened(0.2) if burning else LODGE.darkened(0.15))
	Ink.polyline(pen, roof + PackedVector2Array([roof[0]]), Color(0.08, 0.06, 0.05), 1.5, true)
	if burning:
		var f := p + Vector2(0, r * 0.05)
		var c := SelvaHunt.LODGE_COLOUR if kindled else UiTheme.EMBER
		Ink.colored_polygon(pen, PackedVector2Array([f + Vector2(0, -r * 0.75), f + Vector2(r * 0.42, r * 0.3), f + Vector2(-r * 0.42, r * 0.3)]), c)


## The Heart Oak: a broad round crown.
func _oak_icon(p: Vector2, r: float) -> void:
	Ink.circle(pen, p, r, Color(0.1, 0.2, 0.1))
	Ink.circle(pen, p + Vector2(-r * 0.12, -r * 0.12), r * 0.78, Color(0.44, 0.7, 0.34))
	Ink.circle(pen, p + Vector2(-r * 0.28, -r * 0.3), r * 0.3, Color(0.7, 0.88, 0.5))


## The Trophy Hall's gate: an arch, its leaves shut or open.
func _gate_icon(p: Vector2, r: float, open: bool) -> void:
	pen.draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), Color(0.08, 0.07, 0.07))
	pen.draw_rect(Rect2(p - Vector2(r * 0.8, r * 0.8), Vector2(r * 1.6, r * 1.6)), SelvaHall.STONE.lightened(0.25))
	var door := Color(0.85, 0.66, 0.28) if open else SelvaHall.OCHRE
	if open:
		pen.draw_rect(Rect2(p - Vector2(r * 0.4, r * 0.5), Vector2(r * 0.8, r * 1.3)), Color(0.05, 0.04, 0.04))
	Ink.arc(pen, p + Vector2(0, -r * 0.1), r * 0.42, PI, TAU, 10, door, 2.5, true)
	pen.draw_line(p + Vector2(-r * 0.42, -r * 0.1), p + Vector2(-r * 0.42, r * 0.8), door, 2.5)
	pen.draw_line(p + Vector2(r * 0.42, -r * 0.1), p + Vector2(r * 0.42, r * 0.8), door, 2.5)


## On the minimap, at its edge, the way to something beyond it.
func _edge_arrow(to: Vector2, col: Color) -> void:
	var c := size * 0.5
	var dir := (_to_map(to.x, to.y) - c).normalized()
	var tip := c + dir * (minf(size.x, size.y) * 0.5 - 6.0)
	var side := dir.orthogonal()
	var head := PackedVector2Array([tip, tip - dir * 12.0 + side * 7.0, tip - dir * 8.5, tip - dir * 12.0 - side * 7.0])
	Ink.colored_polygon(pen, head, col)
	Ink.polyline(pen, head + PackedVector2Array([head[0]]), Color(0.04, 0.03, 0.05, 0.9), 1.5, true)


func _draw_players() -> void:
	var hunt := world.selva_hunt
	for t in world.players:
		if t is Avatar and not t.dead and not Net.is_foe((t as Avatar).peer):
			var p := _to_map(t.global_position.x, t.global_position.z)
			var r := 4.5 if follow else 6.0
			if hunt and hunt.quarry != 0 and world.peer_of(t) == hunt.quarry:
				Ink.arc(pen, p, r + 4.0 + sin(_t * 5.0), 0.0, TAU, 16, Color(1.0, 0.3, 0.22, 0.9), 2.0, true)
			Ink.circle(pen, p, r, Net.team_colour((t as Avatar).team))
			Ink.arc(pen, p, r, 0.0, TAU, 12, UiTheme.BONE, 1.5)
			_reserve(p, r)
	var me := world.player
	if me == null:
		return
	var p := _to_map(me.global_position.x, me.global_position.z)
	var d := Vector2(-sin(me.yaw), -cos(me.yaw))
	var side := d.orthogonal()
	var k := 0.8 if follow else 1.0
	if hunt and hunt.quarry != 0 and world.peer_of(me) == hunt.quarry:
		Ink.arc(pen, p, 14.0 * k + sin(_t * 5.0), 0.0, TAU, 20, Color(1.0, 0.3, 0.22, 0.9), 2.0, true)
	var arrow := PackedVector2Array([p + d * 12.0 * k, p - d * 6.0 * k + side * 7.0 * k, p - d * 3.0 * k, p - d * 6.0 * k - side * 7.0 * k])
	Ink.colored_polygon(pen, arrow, UiTheme.EMBER)
	Ink.polyline(pen, arrow + PackedVector2Array([arrow[0]]), Color(0.1, 0.05, 0.02), 1.5, true)
	_reserve(p, 12.0 * k)


## The names: places (a dot and its name) before the parts of the land, each where it covers nothing
## already drawn; a lodge, the Hall and the Heart Oak are named beside their own marks.
func _draw_names() -> void:
	if world.astra_war:
		return # (its regions are named with whose they are, _draw_astravale)
	if follow:
		return # The minimap has marks and no words: they covered it, and each other (DEC-041).
	var fs := 12 if follow else clampi(int(size.x / 42.0), 13, 18)
	var lodges := {}
	for s: Dictionary in world.sanctuary_spots:
		lodges[str(s["name"])] = s["at"]
	var lit := world.selva_hunt.lit_lodge() if world.selva_hunt else {}
	var lit_name := str(lit.get("name", ""))
	# The lodge to run for first, so that its name is always shown.
	if lit_name != "" and lodges.has(lit_name):
		var at: Vector3 = lodges[lit_name]
		_place_label(lit_name, _to_map(at.x, at.z), fs, SelvaHunt.LODGE_COLOUR, false, _icon_r() + 3.0)
	var regions: Array[Dictionary] = []
	for mark: Dictionary in world.map_marks:
		var text := str(mark["name"])
		if text == "boss" or text == lit_name:
			continue # where a boss rises is for the director to know, not the players
		if mark.get("region", false):
			regions.append(mark)
			continue
		var at: Vector2 = mark["at"]
		var own := false
		if lodges.has(text):
			at = Vector2((lodges[text] as Vector3).x, (lodges[text] as Vector3).z)
			own = true
		elif world.heart_oak_at != Vector3.INF and at.distance_to(Vector2(world.heart_oak_at.x, world.heart_oak_at.z)) < 14.0:
			at = Vector2(world.heart_oak_at.x, world.heart_oak_at.z)
			own = true
		elif world.selva_hall and at.distance_to(Vector2(world.selva_hall.gate_at.origin.x, world.selva_hall.gate_at.origin.z)) < 16.0:
			at = Vector2(world.selva_hall.gate_at.origin.x, world.selva_hall.gate_at.origin.z)
			own = true
		var p := _to_map(at.x, at.y) + Vector2(0, float(mark.get("label_offset", 0.0)))
		if follow and not Rect2(Vector2.ZERO, size).grow(-4.0).has_point(p):
			continue
		if not own:
			Ink.circle(pen, p, 3.0, Color(0.06, 0.05, 0.05))
			Ink.circle(pen, p, 2.0, INK)
			_reserve(p, 3.0)
		_place_label(text, p, fs, INK, false, (_icon_r() if own else 3.0) + 3.0)
	for mark: Dictionary in regions:
		var at: Vector2 = mark["at"]
		_place_label(str(mark["name"]).to_upper(), _to_map(at.x, at.y), fs - 2, REGION_INK, true)


## A name near a point: under it, over it, to its right or to its left (across it, for a region),
## wherever it covers nothing already drawn; left out if it fits nowhere.
func _place_label(text: String, p: Vector2, fs: int, col: Color, across: bool, gap := 3.0) -> void:
	text = Lingo.say(text)
	var font := UiTheme.bold_font()
	var key := "%s|%d" % [text, fs]
	if not _sizes.has(key):
		_sizes[key] = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w: float = _sizes[key]
	var h := float(fs)
	var spots: Array[Vector2] # each the top-left of the name
	if across:
		spots = [p + Vector2(-w * 0.5, -h * 0.5), p + Vector2(-w * 0.5, -h * 1.6), p + Vector2(-w * 0.5, h * 0.6)]
	else:
		spots = [p + Vector2(-w * 0.5, gap), p + Vector2(-w * 0.5, -gap - h), p + Vector2(gap + 2.0, -h * 0.5), p + Vector2(-gap - 2.0 - w, -h * 0.5)]
	var inside := Rect2(Vector2.ZERO, size).grow(-3.0)
	for at: Vector2 in spots:
		var box := Rect2(at, Vector2(w, h)).grow(2.0)
		if not inside.encloses(box):
			continue
		var free := true
		for r: Rect2 in _taken:
			if r.intersects(box):
				free = false
				break
		if not free:
			continue
		_taken.append(box)
		var base := at + Vector2(0, h * 0.82)
		pen.draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, 4 if not across else 3, Color(0.03, 0.03, 0.04, 0.85 * col.a))
		pen.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, col)
		return


## Whether a mark at `p` on the panel would show on it. (Off the minimap's edge there is nothing to draw.)
func _on_it(p: Vector2, reach := 16.0) -> bool:
	return p.x > -reach and p.y > -reach and p.x < size.x + reach and p.y < size.y + reach


func _reserve(p: Vector2, r: float) -> void:
	_taken.append(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0))


## The minimap's frame, and N at the top.
func _draw_mini_frame() -> void:
	var font := UiTheme.bold_font()
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.set_corner_radius_all(MINI_CORNER)
	frame.set_border_width_all(2)
	frame.border_color = Color(UiTheme.BONE, 0.75)
	Ink.style_box(pen, frame, Rect2(Vector2.ZERO, size))
	var n := Vector2(size.x * 0.5, 1.0)
	Ink.circle(pen, n + Vector2(0, 8), 8.0, Color(0.04, 0.05, 0.07, 0.75))
	pen.draw_string(font, n + Vector2(-5, 13), "N", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, UiTheme.BONE)


func _draw_compass(c: Vector2) -> void:
	var font := UiTheme.bold_font()
	Ink.circle(pen, c, 18.0, Color(0.04, 0.05, 0.07, 0.75))
	Ink.arc(pen, c, 18.0, 0.0, TAU, 24, Color(UiTheme.BONE, 0.6), 1.5, true)
	Ink.colored_polygon(pen, PackedVector2Array([c + Vector2(0, -15), c + Vector2(5, 0), c + Vector2(-5, 0)]), UiTheme.EMBER)
	Ink.colored_polygon(pen, PackedVector2Array([c + Vector2(0, 15), c + Vector2(5, 0), c + Vector2(-5, 0)]), Color(UiTheme.BONE, 0.7))
	pen.draw_string(font, c + Vector2(-5, -21), "N", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, UiTheme.BONE)
	_taken.append(Rect2(c - Vector2(20, 38), Vector2(40, 58)))


## What each mark of the key says. The box is as wide as the longest of them in the language spoken.
const KEY := {"you": "You", "ally": "Ally", "lodge": "Lodge", "lit": "Lodge to run for", "hall": "Trophy Hall", "thicket": "Thicket: hide", "hunted": "Hunted", "bell_silent": "Silent or cut: go!", "bell_ringing": "Ringing: heals you", "lift": "Bell-lift", "vespers": "Ferry airship", "boarding": "Board an airship", "gate": "Gate", "gate_hurt": "Gate damaged: mend it", "gate_open": "Gate broken", "portal": "Open portal", "altar": "Altar awake: hold it", "chest": "Wreck chest, dry", "boss": "Boss", "region_ours": "Region of yours", "region_theirs": "To be taken", "region_struck": "Under attack", "ward": "Ward-stone: break it", "light_bridge": "Bridge", "sun_stone": "Sun-stone: break it by day", "dark": "Night: the statues wake", "sanctuary": "Sanctuary: heals", "great_gun": "Loaded gun: fire it", "open_water": "Open water", "longship": "Longship", "beast_gong": "Gong: shakes its legs", "fodder": "Fodder: mends its legs", "sail_wagon": "Wagon: throw it off", "deed": "To do here", "fountain": "Fountain: heals"}
const KEY_SIZE := 14


static func key_width(rows: Array) -> float:
	var most := 0.0
	for row: String in rows:
		most = maxf(most, UiTheme.bold_font().get_string_size(Lingo.say(KEY[row]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, KEY_SIZE).x)
	return most + 44.0


## The marks this map has.
func key_rows() -> Array[String]:
	var rows: Array[String] = ["you"]
	if Net.active():
		rows.append("ally")
	if not world.sanctuary_spots.is_empty():
		rows.append_array(["lodge", "lit"])
	if world.selva_hall:
		rows.append("hall")
	if not world.thickets.is_empty():
		rows.append("thicket")
	if world.selva_hunt:
		rows.append("hunted")
	if world.campana_war:
		rows.append_array(["bell_silent", "bell_ringing", "lift", "boarding", "vespers", "sanctuary"])
	if world.fort:
		rows.append_array(["gate", "gate_hurt", "gate_open"])
	if world.portals:
		rows.append("portal")
	if world.fonta_rites:
		rows.append("altar")
	if world.tide and not world.tide.salvage().is_empty():
		rows.append("chest")
	if _goals().any(func(g: Array) -> bool: return g[1] == "skull"):
		rows.append("boss")
	if world.astra_war:
		rows.append_array(["region_ours", "region_theirs", "region_struck"])
		rows.append_array(["sun_stone", "dark"] if world.inner_sun else ["ward", "light_bridge"])
	if world.land:
		rows.append_array(world.land.keys())
	return rows


## A key to them, in the bottom-left corner of a sheet so high.
func _draw_legend(rows: Array[String], bottom: float) -> void:
	var font := UiTheme.bold_font()
	const ROW := 22.0
	var box := Rect2(8.0, bottom - 12.0 - rows.size() * ROW, key_width(rows), rows.size() * ROW + 6.0)
	pen.draw_rect(box, Color(0.03, 0.04, 0.05, 0.72))
	_taken.append(box)
	var y := box.position.y + ROW * 0.5 + 3.0
	for row in rows:
		var p := Vector2(box.position.x + 16.0, y)
		match row:
			"you":
				Ink.colored_polygon(pen, PackedVector2Array([p + Vector2(0, -8), p + Vector2(6, 6), p + Vector2(0, 3), p + Vector2(-6, 6)]), UiTheme.EMBER)
			"ally":
				Ink.circle(pen, p, 5.0, Net.team_colour(0))
			"lodge":
				_lodge_icon(p, 7.0, false, false)
			"lit":
				_lodge_icon(p, 7.0, true, false)
			"hall":
				_gate_icon(p, 7.0, false)
			"thicket":
				pen.draw_rect(Rect2(p - Vector2(7, 6), Vector2(14, 12)), Color(0.05, 0.13, 0.07))
				for i in 3:
					pen.draw_line(p + Vector2(-6 + i * 5, 5), p + Vector2(-3 + i * 5, -5), Color(0.02, 0.05, 0.03), 1.5)
			"hunted":
				Ink.arc(pen, p, 7.0, 0.0, TAU, 16, Color(1.0, 0.3, 0.22, 0.9), 2.0, true)
			"bell_silent":
				_bell_icon(p, 7.0, true, 0.0)
			"bell_ringing":
				_bell_icon(p, 7.0, false, 0.0)
			"lift":
				_lift_icon(p, 6.0)
			"vespers":
				Ink.colored_polygon(pen, PackedVector2Array([p + Vector2(9, 0), p + Vector2(0, -4), p + Vector2(-7, -3), p + Vector2(-7, 3), p + Vector2(0, 4)]), Color(0.7, 0.82, 1.0))
			"boarding":
				Ink.circle(pen, p, 7.0, Color(0.62, 0.82, 1.0))
				pen.draw_texture_rect(Icons.glyph("anchor"), Rect2(p - Vector2.ONE * 5.0, Vector2.ONE * 10.0), false, Color(0.04, 0.06, 0.1))
			"gate", "gate_hurt", "gate_open":
				var tone := Color(0.72, 0.5, 0.26) if row == "gate" else Color(0.95, 0.65, 0.25) if row == "gate_hurt" else Color(1.0, 0.3, 0.22)
				pen.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), tone)
				Ink.rect(pen, Rect2(p - Vector2(5, 5), Vector2(10, 10)), UiTheme.NIGHT, false, 1.5)
			"portal":
				Ink.circle(pen, p, 5.0, PORTAL)
			"altar":
				_token(p, 6.5, "hand", ALTAR)
			"chest":
				_token(p, 6.5, "anchor", SALVAGE)
			"boss":
				_token(p, 6.5, "skull", BOSS)
			"region_ours":
				Ink.circle(pen, p, 6.5, AstraWar.FLAG_BLUE)
			"region_theirs":
				Ink.circle(pen, p, 6.5, Color(AstraHud.RED, 0.75))
			"region_struck":
				Ink.arc(pen, p, 6.5, _t, _t + TAU * 0.6, 12, Color(1.0, 0.6, 0.25), 3.0, true)
			"dark":
				pen.draw_rect(Rect2(p - Vector2(7, 6), Vector2(14, 12)), Color(0.05, 0.08, 0.24))
				pen.draw_line(p + Vector2(-7, -6), p + Vector2(7, -6), Color(1.0, 0.8, 0.4), 2.0)
			"ward", "sun_stone":
				_ward_icon(p, 6.0)
			"light_bridge":
				pen.draw_line(p - Vector2(8, 0), p + Vector2(8, 0), Color(0.93, 0.86, 0.72), 4.0, true)
			"great_gun":
				Ink.circle(pen, p, 5.0, Color(1.0, 0.8, 0.36))
			"open_water":
				pen.draw_rect(Rect2(p - Vector2(7, 6), Vector2(14, 12)), Color(0.46, 0.64, 0.78))
				pen.draw_rect(Rect2(p - Vector2(5, 4), Vector2(10, 8)), Color(0.02, 0.1, 0.2))
			"beast_gong":
				Ink.circle(pen, p, 4.0, Color(1.0, 0.8, 0.36))
			"fodder":
				Ink.circle(pen, p, 3.4, Color(0.95, 0.82, 0.45))
			"longship", "sail_wagon":
				Ink.circle(pen, p, 5.5, Color(1.0, 0.5, 0.3))
			"deed":
				_token(p, 6.5, "sluice", Color(1.0, 0.8, 0.42))
			"fountain":
				Ink.circle(pen, p, 5.5, Color(0.35, 0.85, 1.0))
			"sanctuary":
				pen.draw_texture_rect(Icons.glyph("heart"), Rect2(p - Vector2.ONE * 6.0, Vector2.ONE * 12.0), false, EffectText.COLORS["heal"])
		pen.draw_string(font, p + Vector2(16, 5), Lingo.say(KEY[row]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, KEY_SIZE, UiTheme.BONE)
		y += ROW


## Landmarks beyond the land: islands hanging overhead (their shadow and a dashed edge), glowing
## rifts, rings of standing stones, portals, waystones, waterfalls, arches of rock, ruins and mines.
func _draw_features() -> void:
	var scale := _ppm
	var pulse := 0.75 + 0.25 * sin(_t * 2.2)
	for f: Dictionary in world.map_features:
		var at: Vector2 = f["at"]
		if follow and not _view.grow(float(f["size"]) + 12.0).has_point(at):
			continue
		var p := _to_map(at.x, at.y)
		var s := float(f["size"]) * scale
		match f["kind"]:
			"island":
				Ink.circle(pen, p, s * 0.55, Color(0.05, 0.03, 0.1, 0.32))
				for i in 12:
					var a0 := TAU * i / 12.0 + _t * 0.08
					Ink.arc(pen, p, s * 0.55, a0, a0 + TAU / 24.0, 3, Color(0.75, 0.68, 0.9, 0.55), 1.5, true)
				Ink.circle(pen, p, 2.0, Color(0.45, 0.95, 0.92, pulse))
			"rift":
				var along: Vector2 = f["dir"] * s * 0.5
				pen.draw_line(p - along, p + along, Color(0.62, 0.42, 1.0, 0.35), 6.0, true)
				pen.draw_line(p - along, p + along, Color(0.82, 0.66, 1.0, pulse), 2.0, true)
			"stones":
				Ink.arc(pen, p, s, 0.0, TAU, 24, Color(0.55, 1.0, 0.92, 0.8), 2.0, true)
				for i in 8:
					var a := TAU * i / 8.0
					Ink.circle(pen, p + Vector2(cos(a), sin(a)) * s, 2.2, UiTheme.BONE)
			"portal", "great_portal":
				Ink.circle(pen, p, 7.0, Color(0.35, 0.65, 1.0, 0.25 * pulse))
				Ink.arc(pen, p, 5.0, 0.0, TAU, 20, Color(0.55, 0.85, 1.0), 2.5, true)
			"waystone":
				Ink.circle(pen, p, 3.0, Color(0.45, 0.95, 0.92, pulse))
			"falls":
				# White water dropping over a dark lip, spreading into foam.
				var across: Vector2 = f["dir"] * maxf(s, 5.0) * 0.6
				pen.draw_line(p - across, p + across, Color(0.2, 0.18, 0.24), 4.0, true)
				for k in 3:
					var x := -0.5 + k * 0.5
					pen.draw_line(p + across * x, p + across * x + Vector2(across.y, -across.x).normalized() * -8.0, Color(0.85, 0.95, 1.0, 0.85), 2.0, true)
				Ink.circle(pen, p + Vector2(across.y, -across.x).normalized() * -9.0, 4.0, Color(0.85, 0.95, 1.0, 0.45))
			"arch":
				# Seen from above: two feet of rock and the span between them.
				var half: Vector2 = f["dir"] * s * 0.5
				pen.draw_line(p - half, p + half, Color(0.48, 0.62, 0.36, 0.9), 4.0, true)
				Ink.circle(pen, p - half, 3.5, Color(0.42, 0.4, 0.43))
				Ink.circle(pen, p + half, 3.5, Color(0.42, 0.4, 0.43))
			"ruins":
				# A ring of broken columns round a floor of slabs.
				Ink.circle(pen, p, maxf(s, 4.0), Color(0.42, 0.4, 0.43, 0.35))
				for i in 8:
					var a := TAU * i / 8.0
					Ink.circle(pen, p + Vector2(cos(a), sin(a)) * maxf(s, 4.0), 1.8, Color(0.75, 0.72, 0.66))
			"lighthouse":
				# A white tower with a ring round it: lit, a beam turning.
				Ink.circle(pen, p, 4.5, Color(0.86, 0.84, 0.78))
				Ink.arc(pen, p, 6.5, 0.0, TAU, 20, Color(0.66, 0.2, 0.16), 2.0, true)
			"wreck":
				# A hull lying on the sand.
				var along: Vector2 = f["dir"] * s * 0.5
				pen.draw_line(p - along, p + along, Color(0.36, 0.25, 0.17), 5.0, true)
				pen.draw_line(p - along * 0.9, p + along * 0.9, Color(0.55, 0.2, 0.15), 1.5, true)
			"bell_tower":
				pen.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(0.6, 0.6, 0.58))
				Ink.circle(pen, p, 1.6, Color(0.32, 0.5, 0.42))
			"quay", "mole":
				var stretch: Vector2 = f["dir"] * s * 0.5
				if f["kind"] == "mole":
					stretch = Vector2(-stretch.y, stretch.x) # a mole runs out to sea, across its piece's X
				pen.draw_line(p - stretch, p + stretch, Color(0.52, 0.52, 0.5), 4.0 if f["kind"] == "mole" else 2.5, true)
			"mine":
				# A dark mouth in a timber frame.
				var across: Vector2 = f["dir"] * maxf(s, 4.0) * 0.6
				pen.draw_line(p - across, p + across, Color(0.46, 0.32, 0.2), 5.0, true)
				Ink.circle(pen, p, 3.0, Color(0.04, 0.03, 0.05))


## A stronghold's gates, coloured by how they stand (open gates in red), and its heart or portal.
func _draw_stronghold() -> void:
	var fort := world.fort
	if fort == null:
		return
	var font := UiTheme.bold_font()
	for g: Dictionary in fort.gates:
		var at: Vector3 = g["at"]
		var p := _to_map(at.x, at.z)
		var col := Color(0.72, 0.5, 0.26)
		if not g["closed"]:
			col = Color(1.0, 0.3, 0.22)
		elif float(g["hp"]) < Fort.GATE_HP:
			col = Color(0.95, 0.65, 0.25)
		pen.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), col)
		Ink.rect(pen, Rect2(p - Vector2(5, 5), Vector2(10, 10)), UiTheme.NIGHT, false, 1.5)
		_reserve(p, 6.0)
		if follow:
			if not g["closed"]:
				Ink.arc(pen, p, 9.0 + sin(_t * 6.0) * 2.0, 0.0, TAU, 20, Color(col, 0.9), 2.0, true)
			continue
		var out: Vector3 = g["dir"]
		var label_at := p + Vector2(out.x, out.z) * 14.0 + Vector2(-5, 6)
		pen.draw_string_outline(font, label_at, Lingo.initial(g["short"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, 4, Color(UiTheme.NIGHT, 0.8))
		pen.draw_string(font, label_at, Lingo.initial(g["short"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, col)
	var heart := _to_map(fort.heart_at.x, fort.heart_at.z)
	var share := clampf(fort.heart_hp / Fort.HEART_HP, 0.0, 1.0)
	Ink.arc(pen, heart, 9.0, -PI * 0.5, -PI * 0.5 + TAU * share, 32, Color(0.9, 0.3, 0.24) if share < 0.35 else UiTheme.MIST, 3.0, true)


func _gui_input(event: InputEvent) -> void:
	if not targeting:
		return
	# A spot is chosen when the finger lifts (Mario, 14 Dec 2026: taps act on release).
	var at := Vector2.ZERO
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		at = event.position
	elif event is InputEventScreenTouch and not event.pressed and not event.canceled:
		at = event.position
	else:
		return
	selected_spot = _from_map(at)
	selected_spot.y = world.ground_at(selected_spot)
	selected.emit(selected_spot)
	accept_event()
	queue_redraw()
