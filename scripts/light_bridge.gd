class_name LightBridge
extends Node3D
## A bridge of light between two of Astravale's regions (docs/ASTRAVALE.md). Dark, there is nothing there:
## no floor, no way over it for anything that walks (PathGrid) and no height to stand on (Terrain "dark").
## Lit, it is laid from both ends to the middle (SPREAD seconds), and holds. Who lights it is the war's
## business (AstraWar.bridges_wanted).

const SPREAD := 2.2
const STEP := 1.5
const RAIL := 0.6 # how high its curbs stop a walk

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
	var parts := int(long / STEP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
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
			# The light: its tread, and a low curb each side. UV: x across (-1 to 1), y metres along; UV2.x how
			# far from the nearer end, 0 to 1; UV2.y whether it is a curb.
			for band: Array in [[-half, half, 0.0, 0.0, 0.0], [-half, -half - 0.12, 0.0, 0.42, 1.0], [half, half + 0.12, 0.0, 0.42, 1.0]]:
				var corners: Array[Vector3] = [last + side * band[0] + Vector3.UP * band[2], last + side * band[1] + Vector3.UP * band[3],
					at + side * band[1] + Vector3.UP * band[3], at + side * band[0] + Vector3.UP * band[2]]
				var s0 := float(n - 1) / parts
				var marks := [Vector2(-1.0, s0), Vector2(1.0, s0), Vector2(1.0, s), Vector2(-1.0, s)]
				for k: int in [0, 1, 2, 0, 2, 3]:
					var m: Vector2 = marks[k]
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(m.x, m.y * long))
					st.set_uv2(Vector2(1.0 - absf(m.y * 2.0 - 1.0), band[4]))
					st.add_vertex(corners[k] + Vector3.UP * 0.02)
		last = at
	_mesh = MeshInstance3D.new()
	_mesh.mesh = st.commit()
	_look = ShaderMaterial.new()
	_look.shader = load("res://assets/shaders/light_bridge.gdshader")
	_look.set_shader_parameter("hue", Vector3(1.0, 0.86, 0.6))
	_look.set_shader_parameter("other", Vector3(0.62, 0.55, 1.0))
	_mesh.material_override = _look
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.visible = false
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
	_set_way(false)


## Whether it can be walked: its cells, its floor, its height.
func _set_way(open: bool) -> void:
	deck["dark"] = not open
	_body.collision_layer = Terrain.LAYER if open else 0
	var half: float = deck["half"]
	for c in _cells:
		var at := world.grid.to_world(c)
		var q := world.terrain._deck_place(deck, at.x, at.z)
		world.grid.astar.set_point_solid(c, not open or q.y > half - PathGrid.KEEP_IN)


func set_lit(on: bool, at_once := false) -> void:
	if on == lit and not at_once:
		return
	lit = on
	if on:
		_set_way(true)
		_mesh.visible = true
		if at_once:
			_shown = 1.0
		elif world.player:
			AstraBeam.hear(world, "astra_bridge", middle(), 4.0)
	else:
		_set_way(false)
		if at_once:
			_shown = 0.0
			_mesh.visible = false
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
	if _shown <= 0.0:
		_mesh.visible = false
