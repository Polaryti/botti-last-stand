class_name LightBridge
extends Node3D
## A bridge over a rift between two of Astravale's regions (docs/ASTRAVALE.md): the slabs of a road that broke.
## Shut, they hang loose far under the way: no floor, no way over for anything that walks (PathGrid) and no
## height to stand on (Terrain "dark"). Opened, they rise from both ends to the middle and lock (SPREAD
## seconds), light in their seams. Who opens it is the war's business (AstraWar.bridge_lit).

const SPREAD := 2.0
const STEP := 1.5
const RAIL := 0.6 # how high its curbs stop a walk
const CLEAR := 0.75 # how far inside its curbs a way over keeps: a body and a bit (LL-099)

var world: World
var deck: Dictionary
var ends := Vector2i.ZERO # the regions it joins
var index := 0
var lit := false
var _shown := 0.0
var _body: StaticBody3D
var _mesh: MeshInstance3D
var _look: ShaderMaterial
var _cells: Array[Vector2i] = []


func _init(w: World, bridge: Dictionary, joins: Vector2i, number: int) -> void:
	world = w
	deck = bridge
	ends = joins
	index = number
	name = "LightBridge%d" % number


func _ready() -> void:
	var a: Vector2 = deck["a"]
	var e: Vector2 = deck["b"]
	var along2: Vector2 = deck["along"]
	var along := Vector3(along2.x, 0, along2.y)
	var side := Vector3.UP.cross(along)
	var long: float = deck["length"]
	var half: float = deck["half"]
	_body = StaticBody3D.new()
	_body.collision_layer = 0
	_body.collision_mask = 0
	add_child(_body)
	var parts := maxi(4, int(long / STEP))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 900 + index
	var last := Vector3.ZERO
	for n in parts + 1:
		var s := float(n) / parts
		var p := a.lerp(e, s)
		var at := Vector3(p.x, world.terrain.deck_y(deck, s), p.y)
		if n > 0:
			var run := at - last
			var shape := BoxShape3D.new()
			shape.size = Vector3(half * 2.0, 0.4, run.length() + 0.12)
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.transform = Transform3D(Basis.looking_at(run.normalized(), Vector3.UP), (last + at) * 0.5 + Vector3.DOWN * 0.2)
			_body.add_child(cs)
			# Its curbs keep whoever fights on it from walking off by mistake; a jump goes over them.
			for edge: float in [-1.0, 1.0]:
				var rail := BoxShape3D.new()
				rail.size = Vector3(0.3, RAIL, run.length() + 0.12)
				var rs := CollisionShape3D.new()
				rs.shape = rail
				rs.transform = cs.transform.translated_local(Vector3(edge * (half + 0.1), 0.2 + RAIL * 0.5, 0))
				_body.add_child(rs)
			_slab(st, cs.transform, half, run.length(), 1.0 - absf((s - 0.5 / parts) * 2.0 - 1.0), r)
		last = at
	_mesh = MeshInstance3D.new()
	_mesh.mesh = st.commit()
	_look = ShaderMaterial.new()
	_look.shader = load("res://assets/shaders/slab_bridge.gdshader")
	_mesh.material_override = _look
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.extra_cull_margin = 16.0
	add_child(_mesh)
	deck["dark"] = false
	var bounds := Rect2(deck["bounds"])
	var lo := world.grid.to_cell(Vector3(bounds.position.x, 0, bounds.position.y))
	var hi := world.grid.to_cell(Vector3(bounds.end.x, 0, bounds.end.y))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var at := world.grid.to_world(Vector2i(x, y))
			var q := world.terrain._deck_place(deck, at.x, at.z)
			if q.x > 0.0 and q.x < long and q.y < half + 1.0 and world.terrain.island_at(at.x, at.z, -1.4) < 0:
				_cells.append(Vector2i(x, y))
			# Its curbs start on the land: no way is planned along them there or across their ends.
			elif q.x > -0.8 and q.x < long + 0.8 and q.y > half - CLEAR and q.y < half + 0.95:
				world.grid.shut(Vector2i(x, y), true)
	_set_way(false)


## One slab: a tread of two pale stones, a raised curb each side, a gold band, and the seam it locks with. Two
## metres of rough rock hang under it, that it broke from.
static func _slab(st: SurfaceTool, xf: Transform3D, half: float, long: float, far: float, r: RandomNumberGenerator) -> void:
	var own := r.randf()
	var tone := MapAstra.IVORY.darkened(r.randf() * 0.12)
	var seam := Color(1, 1, 1, 0.0)
	var gap := 0.055
	var z := long * 0.5
	var top := 0.215
	var put := func(q: Array, col: Color) -> void: # a quad, anticlockwise from outside
		var nrm := ((q[2] as Vector3) - (q[0] as Vector3)).cross((q[1] as Vector3) - (q[0] as Vector3)).normalized()
		for k: int in [0, 1, 2, 0, 2, 3]:
			var v: Vector3 = q[k]
			st.set_color(col)
			st.set_uv(Vector2(v.x, v.y))
			st.set_uv2(Vector2(far, own))
			st.set_normal(xf.basis * nrm)
			st.add_vertex(xf * v)
	var box := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, shrink: float) -> void:
		var hi := [Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)]
		var low := []
		for v: Vector3 in hi:
			low.append(Vector3(v.x * shrink, y0, v.z * shrink))
		put.call(hi, col)
		for k in 4:
			var n := (k + 1) % 4
			put.call([hi[n], hi[k], low[k], low[n]], col.darkened(0.16 + 0.1 * (k % 2)))
	box.call(-half * 0.62, half * 0.62, -0.12, top, -z + gap, z - gap, tone, 1.0)
	box.call(-half, -half * 0.62 - gap, -0.12, top, -z + gap, z - gap, MapAstra.SHADE.lightened(0.12), 1.0)
	box.call(half * 0.62 + gap, half, -0.12, top, -z + gap, z - gap, MapAstra.SHADE.lightened(0.12), 1.0)
	for side: float in [-1.0, 1.0]:
		var x := side * (half + 0.12)
		box.call(x - 0.17, x + 0.17, -0.1, 0.62, -z + gap, z - gap, MapAstra.PORCELAIN, 1.0)
		box.call(x - 0.2, x + 0.2, 0.62, 0.7, -z + gap * 2.0, z - gap * 2.0, MapAstra.GOLD, 1.0)
	put.call([Vector3(-half, top - 0.05, -z), Vector3(half, top - 0.05, -z), Vector3(half, top - 0.05, z), Vector3(-half, top - 0.05, z)], seam)
	box.call(-half * 0.9, half * 0.9, -1.5 - own, -0.12, -z * 0.95, z * 0.95, MapAstra.ROCK.darkened(0.1 + own * 0.12), 0.45)


## Whether it can be walked: its cells, its floor, its height.
func _set_way(open: bool) -> void:
	deck["dark"] = not open
	_body.collision_layer = Terrain.LAYER if open else 0
	var half: float = deck["half"]
	world.grid.hold()
	for c in _cells:
		var at := world.grid.to_world(c)
		var q := world.terrain._deck_place(deck, at.x, at.z)
		world.grid.shut(c, not open or q.y > half - CLEAR)
	world.grid.let_go()


func set_lit(on: bool, at_once := false) -> void:
	if on == lit and not at_once:
		return
	lit = on
	if on:
		_set_way(true)
		if at_once:
			_shown = 1.0
		elif world.player:
			AstraBeam.hear(world, "astra_bridge", middle(), 4.0)
	else:
		_set_way(false)
		if at_once:
			_shown = 0.0
		elif world.player:
			AstraBeam.hear(world, "astra_bridge_out", middle(), 4.0)
	_look.set_shader_parameter("lit", _shown)


func middle() -> Vector3:
	var p: Vector2 = (deck["a"] as Vector2).lerp(deck["b"], 0.5)
	return Vector3(p.x, world.terrain.deck_y(deck, 0.5), p.y)


func _process(delta: float) -> void:
	var want := 1.0 if lit else 0.0
	if _shown == want:
		return
	_shown = move_toward(_shown, want, delta / SPREAD)
	_look.set_shader_parameter("lit", _shown)
