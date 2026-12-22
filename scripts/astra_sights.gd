class_name AstraSights
extends Node3D
## What moves on Astravale by itself: the broken star and its pieces, the Orrery's heavens, the Quay's
## cranes, the Observatory's great glass and its well, the Foundry's floors, and rings that never stopped.
## All of it goes by the match's clock, so it is the same on every phone; none of it is solid.

const GOLD := MapAstra.GOLD
const PLANETS := [
	{"r": 8.0, "size": 1.3, "speed": 0.34, "tilt": 0.1, "col": Color(0.95, 0.56, 0.38), "ring": false},
	{"r": 11.5, "size": 1.9, "speed": -0.25, "tilt": 0.24, "col": Color(0.42, 0.72, 0.95), "ring": false},
	{"r": 15.5, "size": 2.6, "speed": 0.19, "tilt": -0.16, "col": Color(0.6, 0.45, 0.9), "ring": true},
	{"r": 19.5, "size": 2.1, "speed": 0.15, "tilt": 0.3, "col": Color(0.55, 0.85, 0.66), "ring": false},
	{"r": 23.0, "size": 3.2, "speed": -0.11, "tilt": -0.1, "col": Color(0.92, 0.78, 0.52), "ring": true},
	{"r": 27.0, "size": 1.6, "speed": 0.09, "tilt": 0.2, "col": Color(0.86, 0.5, 0.72), "ring": false},
]

var world: World
var _rings: Array[Dictionary] = []
var _cranes: Array[Dictionary] = []
var _glass: Node3D
var _star: Node3D
var _shards: Array[Dictionary] = []
var _star_glow: MeshInstance3D
var _heavens: Node3D
var _hoops: Array[Node3D] = []
var _worlds: Array[Node3D] = []
var planets_at: Array[Vector3] = [] # where each planet is just now (the Astrarch's fight calls them down)
var planet_goals := {} # planet -> a place it is held at, instead of its orbit
var _clock := 0.0
static var _meshes := {}


func _init(w: World) -> void:
	world = w
	name = "AstraSights"


func _ready() -> void:
	_build_star()


static func _mesh(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var l := MagitechLook.fine()
		build.call(l)
		_meshes[key] = l.commit()
	return _meshes[key]


func _hang(parent: Node3D, mesh: Mesh, at := Vector3.ZERO, crystal := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if crystal:
		mi.material_override = MagitechLook.crystal_material()
	parent.add_child(mi)
	return mi


func _node(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


# --- The star ----------------------------------------------------------------------------------------

## It broke and never finished falling: a burning heart, and round it the pieces it broke into, each still
## drifting on the way it was thrown.
func _build_star() -> void:
	_star = _node(self, AstraLand.STAR)
	var r := RandomNumberGenerator.new()
	r.seed = 4411
	_hang(_star, _mesh("heart", func(l: LowPoly) -> void:
		l.ovoid(Vector3.ZERO, Vector3(9, 11, 9), Color(1.0, 0.95, 0.8), Color(1.0, 0.78, 0.5), 7, 12)
		for k in 14:
			var way := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized()
			MagitechLook.gem(l, way * 8.0, way, r.randf_range(9.0, 18.0), r.randf_range(1.6, 3.4), Color(1.0, 0.86, 0.62))
		pass), Vector3.ZERO, true)
	for k in 16:
		var a := TAU * k / 16.0 + r.randf_range(-0.2, 0.2)
		var way := Vector3(cos(a), r.randf_range(-0.42, 0.34), sin(a)).normalized()
		var size := r.randf_range(4.0, 11.0)
		var hue := Color(1.0, 0.8, 0.55).lerp(Color(0.72, 0.5, 1.0), clampf(r.randf() * 1.3, 0.0, 1.0))
		var holder := _node(_star, Vector3.ZERO)
		var seed := r.randi()
		_hang(holder, _mesh("shard%d" % k, func(l: LowPoly) -> void:
			var q := RandomNumberGenerator.new()
			q.seed = seed
			MagitechLook.gem(l, Vector3.ZERO, Vector3(0.3, 1, 0.2), size * 2.6, size * 0.5, hue, 5)
			for m in 3:
				MagitechLook.gem(l, Vector3(q.randf_range(-1, 1), q.randf_range(-1, 1), q.randf_range(-1, 1)) * size * 0.6, Vector3(q.randf_range(-1, 1), 1, q.randf_range(-1, 1)), size * 1.2, size * 0.22, hue.darkened(0.1), 5)
			pass), Vector3.ZERO, true)
		_shards.append({"node": holder, "way": way, "far": r.randf_range(24.0, 62.0), "spin": r.randf_range(-0.12, 0.12), "phase": r.randf() * TAU})
	_star_glow = world.add_glow(AstraLand.STAR, Color(1.0, 0.82, 0.6), 74.0, 0.0, true)
	if _star_glow:
		_star_glow.reparent(self)
	world.add_glow(AstraLand.STAR, Color(0.7, 0.5, 1.0), 120.0, 0.0, true)


# --- Pieces the map hangs here ------------------------------------------------------------------------

## Rings turning about a place, each on an axis of its own: [radius, thickness, speed].
func spin_rings(at: Vector3, rings: Array, col: Color) -> void:
	for k in rings.size():
		var r: float = rings[k][0]
		var thick: float = rings[k][1]
		var n := _node(self, at)
		n.rotation = Vector3(0.5 + k * 0.8, k * 1.1, 0.3 * k)
		var mi := _hang(n, _mesh("ring%.2f_%.2f_%s" % [r, thick, col.to_html()], func(l: LowPoly) -> void:
			MagitechLook.ring(l, Vector3.ZERO, Vector3.UP, r, thick, col, 28)
			for q in 4:
				var a := TAU * q / 4.0
				MagitechLook.gem(l, Vector3(cos(a), 0, sin(a)) * r, Vector3(cos(a), 0, sin(a)), thick * 9.0, thick * 2.2, col.lightened(0.15))
			pass))
		mi.visibility_range_end = 150.0
		_rings.append({"node": n, "speed": float(rings[k][2]), "axis": Vector3(1, 0.4 * k, 0.6).normalized(), "rest": n.basis})


func add_crane(top: Vector3, phase: float) -> void:
	var arm := _node(self, top)
	_hang(arm, _mesh("crane_arm", func(l: LowPoly) -> void:
		MapAstra.rib(l, MapAstra.bend(Vector3(0, 0, -3.4), Vector3(0, 2.2, 1.0), Vector3(0, 1.2, 9.6), 8), 0.42, 0.14, MapAstra.PORCELAIN)
		l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.9, 0), 0.8, 0.6, 9, GOLD)
		l.box(Vector3(0, -0.1, -3.4), Vector3(1.3, 1.3, 1.5), MapAstra.NIGHT)
		l.box(Vector3(0, -0.1, -3.4), Vector3(1.38, 0.2, 1.58), GOLD)))
	var load_at := _node(arm, Vector3(0, 1.0, 9.4))
	_hang(load_at, _mesh("crane_load", func(l: LowPoly) -> void:
		l.prism(Vector3.ZERO, Vector3(0, -1.0, 0), 0.04, 0.04, 4, GOLD)
		l.box(Vector3(0, -1.7, 0), Vector3(1.5, 1.3, 1.9), MapAstra.DUSK)
		l.box(Vector3(0, -1.7, 0), Vector3(1.56, 0.22, 1.96), GOLD)))
	_hang(load_at, _mesh("crane_gem", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, -2.6, 0), Vector3.DOWN, 1.2, 0.24, MapAstra.GLOW)), Vector3.ZERO, true)
	_cranes.append({"arm": arm, "load": load_at, "phase": phase})


## The Observatory's glass: a long tube of gold and enamel in a cradle of rings, always turned to the star.
func add_telescope(at: Vector3) -> void:
	_glass = _node(self, at)
	_hang(_glass, _mesh("telescope", func(l: LowPoly) -> void:
		var tube := [[-6.0, 0.7], [-2.5, 0.85], [0.0, 1.15], [3.5, 1.25], [7.0, 1.6], [10.0, 1.75]]
		for i in tube.size() - 1:
			l.prism(Vector3(0, 0, -float(tube[i][0])), Vector3(0, 0, -float(tube[i + 1][0])), tube[i][1], tube[i + 1][1], 12, MapAstra.PORCELAIN if i % 2 else MapAstra.NIGHT)
			l.prism(Vector3(0, 0, -float(tube[i][0]) + 0.14), Vector3(0, 0, -float(tube[i][0]) - 0.14), float(tube[i][1]) * 1.12, float(tube[i][1]) * 1.12, 12, GOLD)
		l.prism(Vector3(0, 0, -9.9), Vector3(0, 0, -10.3), 1.95, 1.95, 14, GOLD)
		MagitechLook.ring(l, Vector3.ZERO, Vector3.FORWARD, 4.6, 0.2, GOLD, 30)
		for q in 4:
			var a := TAU * (q + 0.5) / 4.0
			l.prism(Vector3(cos(a), sin(a), 0) * 1.1, Vector3(cos(a), sin(a), 0) * 4.6, 0.12, 0.12, 5, MapAstra.PORCELAIN)
		pass))
	_hang(_glass, _mesh("telescope_lens", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0, -10.1), Vector3(1.6, 1.6, 0.5), MapAstra.CYAN, MapAstra.VIOLET, 5, 14)), Vector3.ZERO, true)
	spin_rings(at, [[5.6, 0.14, 0.12], [6.4, 0.14, -0.08]], GOLD)


## A well that lifts: a column of light from the ground to over the top floor.
func add_well(foot: Vector3, r: float, high: float) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = r
	tube.bottom_radius = r
	tube.height = high
	tube.radial_segments = 24
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	var mi := _hang(self, tube, foot + Vector3.UP * high * 0.5)
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/lift_well.gdshader")
	look.set_shader_parameter("hue", Vector3(0.5, 0.88, 1.0))
	look.set_shader_parameter("high", high)
	mi.material_override = look


## A floor that moves (the Foundry's): light running along it the way it carries you.
func add_belt(t: Terrain, a: Vector3, e: Vector3, half: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := Vector3(e.x - a.x, 0, e.z - a.z)
	var long := along.length()
	along /= long
	var side := Vector3(along.z, 0, -along.x)
	var parts := int(long / 2.0)
	for n in parts:
		var s0 := long * n / parts
		var s1 := long * (n + 1) / parts
		var p := a + along * s0
		var q := a + along * s1
		var corners: Array[Vector3] = [p - side * half, p + side * half, q + side * half, q - side * half]
		var marks := [Vector2(-1, s0), Vector2(1, s0), Vector2(1, s1), Vector2(-1, s1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			var c := corners[k]
			c.y = t.ground_height(c.x, c.z) + 0.13
			st.set_normal(Vector3.UP)
			st.set_uv(marks[k])
			st.set_uv2(Vector2(long, 0))
			st.add_vertex(c)
	var mi := _hang(self, st.commit())
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/astra_belt.gdshader")
	mi.material_override = look


## The Orrery's heavens: hoops of gold a hundred feet across, turning through one another, and the worlds
## that go round between them with a small bright star in the middle.
func add_heavens(at: Vector3) -> void:
	_heavens = _node(self, at)
	for spec: Array in [[30.0, 0.34, Vector3(0.36, 0, 0)], [25.5, 0.3, Vector3(-0.3, 0, 0.42)], [18.0, 0.26, Vector3(0.7, 0.4, 0)], [10.0, 0.2, Vector3(1.2, 0, 0.5)]]:
		var n := _node(_heavens, Vector3.ZERO)
		n.rotation = spec[2]
		var r: float = spec[0]
		var thick: float = spec[1]
		_hang(n, _mesh("hoop%.1f" % r, func(l: LowPoly) -> void:
			MagitechLook.ring(l, Vector3.ZERO, Vector3.UP, r, thick, GOLD, 56)
			MagitechLook.ring(l, Vector3(0, 0, 0), Vector3.UP, r * 0.965, thick * 0.4, MapAstra.PORCELAIN, 56)
			for q in 24:
				var a := TAU * q / 24.0
				var out := Vector3(cos(a), 0, sin(a))
				l.prism(out * r * 0.965, out * r * (1.035 if q % 6 else 1.09), thick * 0.35, thick * 0.2, 4, MapAstra.IVORY)
			pass))
		_hoops.append(n)
	for p: Dictionary in PLANETS:
		var n := _node(_heavens, Vector3.ZERO)
		var size: float = p["size"]
		var col: Color = p["col"]
		_hang(n, _mesh("planet%.1f" % size, func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * size, col.lightened(0.1), col.darkened(0.35), 9, 14)
			for q in 3:
				var y := (q - 1) * size * 0.45
				var r := sqrt(maxf(size * size - y * y, 0.01)) * 1.012
				l.prism(Vector3(0, y - size * 0.05, 0), Vector3(0, y + size * 0.05, 0), r, r, 14, col.lerp(GOLD, 0.6))
			if p["ring"]:
				MagitechLook.ring(l, Vector3.ZERO, Vector3(0.3, 1, 0.1), size * 1.7, size * 0.07, GOLD, 26)
				MagitechLook.ring(l, Vector3.ZERO, Vector3(0.3, 1, 0.1), size * 1.95, size * 0.04, MapAstra.PORCELAIN, 26)
			pass))
		_worlds.append(n)
		planets_at.append(at)
	_hang(_heavens, _mesh("small_star", func(l: LowPoly) -> void:
		for k in 12:
			var way := Vector3(sin(k * 2.4), cos(k * 1.7), sin(k * 0.9 + 1.0)).normalized()
			MagitechLook.gem(l, way * 0.8, way, 3.0, 0.5, MapAstra.GLOW)
		pass), Vector3.ZERO, true)
	world.add_glow(at, MapAstra.GLOW, 16.0, 0.0, true)


# --- Every frame --------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_clock = world.director.elapsed if world.director and world.director.running else _clock + delta
	var t := _clock
	if _star:
		_star.rotation.y = t * 0.012
		for s: Dictionary in _shards:
			var n: Node3D = s["node"]
			n.position = (s["way"] as Vector3) * (float(s["far"]) + sin(t * 0.09 + float(s["phase"])) * 3.0)
			n.rotation = Vector3(float(s["phase"]) + t * float(s["spin"]), t * float(s["spin"]) * 1.7, 0.4)
	for r: Dictionary in _rings:
		(r["node"] as Node3D).basis = (r["rest"] as Basis) * Basis(r["axis"], t * float(r["speed"]) * TAU * 0.25)
	for c: Dictionary in _cranes:
		var turn := t * 0.07 + float(c["phase"])
		(c["arm"] as Node3D).rotation.y = turn + sin(turn * 2.0) * 0.4
		(c["load"] as Node3D).rotation = Vector3(sin(t * 0.9 + turn) * 0.06, 0, cos(t * 0.8 + turn) * 0.05)
	if _glass:
		var to := (AstraLand.STAR - _glass.global_position).normalized()
		_glass.basis = Basis.looking_at(to.rotated(Vector3.UP, sin(t * 0.05) * 0.2), Vector3.UP)
	if _heavens:
		for k in _hoops.size():
			_hoops[k].rotation.y = t * (0.05 + 0.03 * k) * (1.0 if k % 2 else -1.0)
		for k in _worlds.size():
			var p: Dictionary = PLANETS[k]
			var a := t * float(p["speed"]) + k * 1.9
			var at := Vector3(cos(a), sin(a) * float(p["tilt"]), sin(a)) * float(p["r"]) + _heavens.position
			if planet_goals.has(k):
				at = planet_goals[k]
			planets_at[k] = planets_at[k].lerp(at, minf(1.0, delta * 1.6)) if planet_goals.has(k) or planets_at[k].distance_to(at) > 2.0 else at
			_worlds[k].position = planets_at[k] - _heavens.position
			_worlds[k].rotation.y = t * 0.4 + k
