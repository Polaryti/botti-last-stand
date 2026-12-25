@tool
class_name EndinsWorks
extends EndinsGround
## What runs, turns, drifts and hangs on Endins (docs/ENDINS.md): water in channels, over sills and through wheels; the
## wheels; smoke, spray, birds and fireflies; washing and bunting. MapEndins says where. What a shader can move is one
## mesh to a region and a kind; what turns is a piece of its own, handed to EndinsLife.

const WET := Color(0.36, 0.33, 0.27)

var _streams := {} # region -> SurfaceTool of running water
var _spills := {} # region -> falling water
var _cloth := {} # region -> what hangs
var _smokes: Array = [] # [where, how big, how high, how fast]
var _sprays: Array = []
var _outs: Array[Vector3] = [] # where a channel leaves a level: no balustrade stands there
var _rills: Array[Vector2] = [] # ways the water comes down the terraces: a bearing, and half as wide as is kept clear


func _tool_of(all: Dictionary) -> SurfaceTool:
	if not all.has(_r):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		all[_r] = st
	return all[_r]


func _life(b: MapBuilder) -> EndinsLife:
	if b.w.endins_life == null:
		b.w.endins_life = EndinsLife.new(b.w)
		b.w.add_child(b.w.endins_life)
	return b.w.endins_life


## A piece that moves: built about its own middle, set down at `at`, moved as EndinsLife says.
func _moving(b: MapBuilder, l: LowPoly, at: Transform3D, how: int, axis := Vector3.BACK, rate := 0.5, from := 0.0) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = l.commit()
	StaticBatch.wear(mi)
	mi.transform = at
	# What is large is seen from across the valley (a mill's sails, a wheel): only the small is put away.
	var size := mi.mesh.get_aabb().size.length()
	mi.visibility_range_end = 0.0 if size > 2.5 else maxf([90.0, 130.0, 180.0][clampi(b.quality, 0, 2)], size * 90.0)
	var life := _life(b)
	life.add_child(mi)
	life.add(mi, how, axis, rate, from)
	return mi


func _open_at(at: Vector3, room: float) -> bool:
	return _outs.any(func(o: Vector3) -> bool: return o.distance_to(at) < room + 0.7)


func _on_tread(x: float, z: float, room: float) -> bool:
	for q in _rills:
		if absf(angle_difference(atan2(x, z), q.x)) * Vector2(x, z).length() < q.y + room:
			return false
	return super(x, z, room)


# --- Water ----------------------------------------------------------------------------------------------------------

func _wet(st: SurfaceTool, at: Vector3, uv: Vector2, white: float, fast: float) -> void:
	st.set_color(Color(white, fast, 0.0, 1.0))
	st.set_uv(uv)
	st.set_normal(Vector3.UP)
	st.add_vertex(at)


## Running water along these places, `wide` across. `white`: how broken it is as it sets out (it calms down).
func _run_water(points: Array[Vector3], wide: float, fast := 0.35, white := 0.0, from := 0.0) -> void:
	var st := _tool_of(_streams)
	var gone := from
	for i in points.size() - 1:
		var way := ((points[i + 1] - points[i]) * Vector3(1, 0, 1)).normalized()
		var before := ((points[i] - points[i - 1]) * Vector3(1, 0, 1)).normalized() if i > 0 else way
		var after := ((points[i + 2] - points[i + 1]) * Vector3(1, 0, 1)).normalized() if i + 2 < points.size() else way
		var s0 := (before + way).normalized().cross(Vector3.UP) * wide * 0.5
		var s1 := (way + after).normalized().cross(Vector3.UP) * wide * 0.5
		var long := points[i].distance_to(points[i + 1])
		var w0 := white * maxf(0.0, 1.0 - (gone - from) / 3.0)
		var w1 := white * maxf(0.0, 1.0 - (gone + long - from) / 3.0)
		for c: Array in [[points[i] - s0, 0.0, 0], [points[i + 1] + s1, 1.0, 1], [points[i] + s0, 1.0, 0], [points[i] - s0, 0.0, 0], [points[i + 1] - s1, 0.0, 1], [points[i + 1] + s1, 1.0, 1]]:
			_wet(st, c[0], Vector2(gone + long * int(c[2]), c[1]), w1 if int(c[2]) else w0, fast)
		gone += long


## A basin of it, running outwards from the middle: `white` in the middle, where something falls in.
func _basin(at: Vector3, r: float, white := 0.0, fast := 0.12, sides := 12) -> void:
	var st := _tool_of(_streams)
	for k in sides:
		var p: Array = []
		for q in 2:
			var a := TAU * (k + q) / sides
			var d := Vector3(cos(a), 0, sin(a))
			p.append([at + d * r * 0.4, at + d * r, 0.25 + 0.5 * absf(fposmod(float(k + q) / sides * 2.0, 2.0) - 1.0)])
		var y0: float = p[0][2]
		var y1: float = p[1][2]
		for c: Array in [[at, 0.0, y0, white], [p[0][0], r * 0.4, y0, white * 0.5], [p[1][0], r * 0.4, y1, white * 0.5],
				[p[0][0], r * 0.4, y0, white * 0.5], [p[0][1], r, y0, 0.0], [p[1][1], r, y1, 0.0],
				[p[0][0], r * 0.4, y0, white * 0.5], [p[1][1], r, y1, 0.0], [p[1][0], r * 0.4, y1, white * 0.5]]:
			_wet(st, c[0], Vector2(c[1], c[2]), c[3], fast)


## Water falling from one place to another, `wide` across: out of the one level, and ever steeper.
func _spill(from: Vector3, to: Vector3, wide: float, broken := 0.2, much := 1.0) -> void:
	var st := _tool_of(_spills)
	var flat := (to - from) * Vector3(1, 0, 1)
	var side := (flat.normalized() if flat.length() > 0.02 else _f.basis.z).cross(Vector3.UP) * wide * 0.5
	var n := clampi(int(from.y - to.y) + 2, 2, 6)
	var way := 0.0
	var last := from
	for k in n:
		var t := (k + 1.0) / n
		var p := Vector3(lerpf(from.x, to.x, t), lerpf(from.y, to.y, t * t), lerpf(from.z, to.z, t))
		var next := way + p.distance_to(last)
		var b0 := broken + (1.0 - broken) * 0.7 * way / maxf(from.y - to.y, 0.5)
		var b1 := broken + (1.0 - broken) * 0.7 * next / maxf(from.y - to.y, 0.5)
		for c: Array in [[last - side, 0.0, way, b0], [p + side, 1.0, next, b1], [last + side, 1.0, way, b0], [last - side, 0.0, way, b0], [p - side, 0.0, next, b1], [p + side, 1.0, next, b1]]:
			st.set_color(Color(clampf(c[3], 0.0, 1.0), 0, 0, much))
			st.set_uv(Vector2(c[1], c[2]))
			st.set_normal(Vector3.UP)
			st.add_vertex(c[0])
		way = next
		last = p


## Where falling water lands: white rings over whatever it lands in, and spray.
func _splash(at: Vector3, r: float, spray := 5) -> void:
	_basin(at, r, 1.0, 0.5, 9)
	for k in spray:
		_sprays.append([at + Vector3(_rng.randf_range(-0.4, 0.4) * r, 0.05, _rng.randf_range(-0.4, 0.4) * r), 0.5 * r, 0.8 * r, _rng.randf_range(0.7, 1.1)])


## A channel over the ground of a level: two rows of stone or tile, and water running between them. One steps over it.
func _runnel(b: MapBuilder, way_points: Array[Vector2], wide := 0.8, fast := 0.35, tiled := false, white := 0.0) -> Array[Vector3]:
	var water: Array[Vector3] = []
	for i in way_points.size() - 1:
		var n := maxi(1, int(way_points[i].distance_to(way_points[i + 1]) / 1.6))
		for k in n:
			var at := way_points[i].lerp(way_points[i + 1], float(k) / n)
			water.append(_p(b, at.x, at.y, 0.075))
			_take(at.x, at.y, wide * 0.5 + 0.35)
	water.append(_p(b, way_points[-1].x, way_points[-1].y, 0.075))
	_kerbs(b, water, wide, tiled)
	_run_water(water, wide, fast, white)
	return water


func _kerbs(b: MapBuilder, water: Array[Vector3], wide: float, tiled := false) -> void:
	for i in water.size() - 1:
		var p := water[i]
		var q := water[i + 1]
		var way := (q - p).normalized()
		var side := way.cross(Vector3.UP).normalized()
		var turn := Basis(way, side.cross(way), side)
		b.xf = Transform3D(Basis.IDENTITY, (p + q) * 0.5)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		for s: float in [-1.0, 1.0]:
			var tone := (TILE if i % 2 else LIME) if tiled else LIME_SHADE.lerp(DRY, _rng.randf() * 0.5)
			l.stuff = Grain.PLAIN if tiled else Grain.STONE
			l.turned_box((p + q) * 0.5 + side * s * (wide * 0.5 + 0.13) - Vector3.UP * 0.05, Vector3(p.distance_to(q) + (0.03 if tiled else -0.04), 0.3 + (0.0 if tiled else _rng.randf_range(-0.03, 0.05)), 0.3), tone, turn)
		l.stuff = Grain.PLAIN
	b.xf = Transform3D.IDENTITY


## How far out a region's level ends at a bearing, against the terrace behind it.
static func yard_edge(a: float) -> float:
	var r := EndinsLand.EDGE - 4.0
	while r > EndinsLand.CORE + 4.0 and EndinsLand.tier(sin(a) * r, cos(a) * r) != EndinsLand.YARD:
		r -= 0.25
	return r + 0.12


## Water down the terraces at a bearing, from terrace `top` to the level: across each in a channel, over its wall in a
## sheet. Gives back the last brink, over the level; what falls from there is for whoever asked.
func _cascade(b: MapBuilder, a: float, top: int, wide := 1.1) -> Vector3:
	var way := -Vector3(sin(a), 0, cos(a)) # the way it runs: down, to the middle of the land
	var side := way.cross(Vector3.UP)
	var turn := Basis(side, Vector3.UP, -way)
	var ends := yard_edge(a)
	_rills.append(Vector2(a, wide * 0.5 + 0.5))
	var last := Vector3.ZERO
	for k in range(top, 0, -1):
		var low := maxf(EndinsLand.edge_of(k, a), ends)
		var high := EndinsLand.edge_of(k + 1, a)
		if high < ends + 1.6:
			break
		var foot := -way * (high - 0.85) + Vector3.UP * (k * EndinsLand.STEP + 0.09)
		var brink := -way * (low - 0.3) + Vector3.UP * (k * EndinsLand.STEP + 0.17)
		var inner := -way * (low + 0.55) + Vector3.UP * (k * EndinsLand.STEP + 0.09)
		var mid: Array[Vector3] = [foot]
		var n := maxi(1, int(foot.distance_to(inner) / 1.5))
		for q in n:
			mid.append(foot.lerp(inner, (q + 1.0) / n))
		_kerbs(b, mid, wide)
		mid.append(-way * (low + 0.2) + Vector3.UP * (k * EndinsLand.STEP + 0.19))
		mid.append(brink)
		_run_water(mid, wide, 0.45, 1.0)
		# The lip it goes over, let into the coping.
		b.xf = Transform3D(Basis.IDENTITY, brink)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		l.stuff = Grain.STONE
		l.turned_box(brink - way * 0.12 - Vector3.UP * 0.12, Vector3(wide + 0.5, 0.2, 0.75), LIME_SHADE, turn)
		for s: float in [-1.0, 1.0]:
			l.turned_box(brink + side * s * (wide * 0.5 + 0.2) - way * 0.35 + Vector3.UP * 0.1, Vector3(0.34, 0.5, 1.15), LIME_SHADE.lightened(0.08), turn)
		l.stuff = Grain.PLAIN
		last = brink
		if low <= ends + 0.01:
			break
		var under := -way * (low - 0.85) + Vector3.UP * ((k - 1) * EndinsLand.STEP + 0.1)
		_spill(brink, under, wide * 0.92)
		_splash(under, wide * 0.62, 3)
	# Where it comes from: out of the mouth of a mask in the wall behind the last.
	var spring := -way * (EndinsLand.edge_of(top + 1, a) - 0.25) + Vector3.UP * (top * EndinsLand.STEP + 1.7)
	b.xf = Transform3D(Basis.IDENTITY, spring)
	var m := b.cell()
	m.base = Transform3D.IDENTITY
	m.turned_box(spring - way * 0.15, Vector3(1.9, 1.9, 0.4), LIME_SHADE, turn)
	m.prism(spring - way * 0.1, spring + way * 0.18, 0.72, 0.62, 12, BRASS)
	for k in 12:
		var t := TAU * k / 12.0
		var d := turn * Vector3(cos(t), sin(t), 0)
		m.prism(spring + d * 0.66 + way * 0.05, spring + d * (1.0 if k % 2 else 0.86) + way * 0.05, 0.09, 0.02, 4, BRASS.darkened(0.1))
	m.turned_box(spring + way * 0.2 - Vector3.UP * 0.12, Vector3(0.5, 0.16, 0.12), OAK_DARK.darkened(0.5), turn)
	var pool := spring + way * 0.6
	pool.y = top * EndinsLand.STEP + 0.1
	_spill(spring + way * 0.24 - Vector3.UP * 0.12, pool, 0.46)
	_splash(pool, 0.7, 2)
	b.xf = Transform3D.IDENTITY
	_outs.append(Vector3(last.x, _f.origin.y, last.z)) # (nor an arch behind the fall)
	return last


## A house of the land, and the smoke of whoever kept a fire in: the tiled ones have chimneys.
func _casa(b: MapBuilder, l: LowPoly, wide: float, deep: float, tall: float, kind: int, lamp := true) -> void:
	super(b, l, wide, deep, tall, kind, lamp)
	if kind == 1:
		var s := 1.0 if _rng.randf() < 0.5 else -1.0
		_chimney(b, l, Vector3(s * wide * 0.27, tall + wide * 0.24 * 0.42, -deep * 0.2), 1.35, _rng.randf() < 0.5)


# --- Wheels ---------------------------------------------------------------------------------------------------------

## A water wheel about X, its buckets between two rims.
static func water_wheel(r: float, wide: float, spokes := 12) -> LowPoly:
	var l := LowPoly.new()
	for s: float in [-0.5, 0.5]:
		for k in spokes * 2:
			var a0 := TAU * k / (spokes * 2)
			var a1 := TAU * (k + 1) / (spokes * 2)
			var p0 := Vector3(s * wide, cos(a0) * r, sin(a0) * r)
			var p1 := Vector3(s * wide, cos(a1) * r, sin(a1) * r)
			l.turned_box((p0 + p1) * 0.5 * Vector3(1, 0.955, 0.955), Vector3(0.09, r * 0.13, p0.distance_to(p1) + 0.05), OAK.darkened(0.07 * (k % 2)), Basis(Vector3.RIGHT, (a0 + a1) * 0.5))
		for k in spokes / 2:
			var a := TAU * k / (spokes / 2)
			l.prism(Vector3(s * wide * 0.9, 0, 0), Vector3(s * wide, cos(a) * r * 0.93, sin(a) * r * 0.93), 0.085, 0.07, 4, OAK_DARK.lightened(0.06))
	for k in spokes * 2:
		var a := TAU * k / (spokes * 2)
		l.turned_box(Vector3(0, cos(a) * r * 0.93, sin(a) * r * 0.93), Vector3(wide * 0.98, r * 0.17, 0.05), OAK.lightened(0.05), Basis(Vector3.RIGHT, a + 0.62))
	l.prism(Vector3(-wide * 0.5 - 0.5, 0, 0), Vector3(wide * 0.5 + 0.5, 0, 0), 0.17, 0.17, 8, OAK_DARK)
	for s: float in [-0.52, 0.52]:
		l.prism(Vector3(s * wide - 0.07, 0, 0), Vector3(s * wide + 0.07, 0, 0), 0.36, 0.36, 10, IRON)
	return l


## A toothed wheel of brass about Z. `first`: the angle its first tooth stands at.
static func gear(r: float, teeth: int, thick := 0.5, first := 0.0) -> LowPoly:
	var l := LowPoly.new()
	var deep := PI * r / teeth * 0.95 # as deep as a tooth is wide
	var root := r - deep * 0.55
	for k in teeth * 2: # its rim
		var a0 := TAU * k / (teeth * 2)
		var a1 := TAU * (k + 1) / (teeth * 2)
		var mid := Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0)
		l.turned_box(mid * (root - r * 0.09), Vector3(r * 0.18, root * TAU / (teeth * 2) * 1.04, thick), BRASS.darkened(0.16 + 0.05 * (k % 2)), Basis(Vector3.BACK, (a0 + a1) * 0.5))
	for k in teeth:
		var a := first + TAU * k / teeth
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-d.y, d.x, 0)
		var w0 := PI * r / teeth * 0.5
		var w1 := w0 * 0.62
		var hw := thick * 0.5
		var p: Array[Vector3] = []
		for z: float in [-hw, hw]:
			p.append_array([d * (root - 0.02) - s * w0 + Vector3(0, 0, z), d * (root - 0.02) + s * w0 + Vector3(0, 0, z), d * (r + deep * 0.45) + s * w1 + Vector3(0, 0, z), d * (r + deep * 0.45) - s * w1 + Vector3(0, 0, z)])
		var c := d * r
		var tone := BRASS.lightened(0.04 * (k % 2))
		for f: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
			l._tri(p[f[0]], p[f[1]], p[f[2]], c, tone if f[0] != 2 else tone.lightened(0.14))
			l._tri(p[f[0]], p[f[2]], p[f[3]], c, tone if f[0] != 2 else tone.lightened(0.14))
	var arms := 6 if r > 2.4 else 5
	for k in arms:
		var a := TAU * k / arms
		l.turned_box(Vector3(cos(a), sin(a), 0) * root * 0.5, Vector3(root * 0.86, r * 0.15, thick * 0.55), BRASS.darkened(0.26), Basis(Vector3.BACK, a))
	l.prism(Vector3(0, 0, -thick * 0.75), Vector3(0, 0, thick * 0.75), r * 0.2, r * 0.2, 12, IRON.lightened(0.06))
	l.prism(Vector3(0, 0, -thick * 0.95), Vector3(0, 0, thick * 0.95), r * 0.09, r * 0.09, 8, BRASS)
	return l


## A train of wheels, each driving the next: [radius, teeth, the way from the one before it (degrees)]. The first turns at
## `rate`; the rest as their teeth say, tooth into gap.
func _gears(b: MapBuilder, at: Transform3D, train: Array, how: int, rate: float, thick := 0.5) -> Array[Vector3]:
	var c := Vector3.ZERO
	var angle := 0.0 # one of its teeth stands there
	var out: Array[Vector3] = []
	var speed := rate
	for i in train.size():
		var r: float = train[i][0]
		var n: int = train[i][1]
		if i > 0:
			var way := deg_to_rad(train[i][2])
			var r0: float = train[i - 1][0]
			var n0: int = train[i - 1][1]
			c += Vector3(cos(way), sin(way), 0) * (r0 + r)
			# How far past the line between them the last one's tooth is, in teeth; this one's gap has to be as far.
			var past := fposmod((way - angle) / (TAU / n0), 1.0)
			angle = way + PI + (past + 0.5) * TAU / n
			speed *= -float(n0) / n
		out.append(at * c)
		_moving(b, gear(r, n, thick, angle), at * Transform3D(Basis.IDENTITY, c), how, Vector3.BACK, speed)
	return out


# --- What drifts ------------------------------------------------------------------------------------------------------

func _smoke(at: Vector3, size := 0.9, high := 5.0, puffs := 6) -> void:
	for k in puffs:
		_smokes.append([at, size, high, 0.16, (k + 0.3 * _rng.randf()) / puffs])


func _chimney(b: MapBuilder, l: LowPoly, at: Vector3, tall := 1.5, lit := true) -> void:
	l.box(at + Vector3(0, tall * 0.5 - 0.4, 0), Vector3(0.62, tall + 0.8, 0.62), LIME.darkened(0.08))
	l.box(at + Vector3(0, tall + 0.04, 0), Vector3(0.84, 0.14, 0.84), CLAY)
	for s: float in [-1.0, 1.0]:
		l.box(at + Vector3(s * 0.2, tall + 0.36, 0), Vector3(0.09, 0.5, 0.5), ROOF, Vector3(0, 0, -s * 26.0))
	if lit:
		_smoke(b.xf * (at + Vector3(0, tall + 0.3, 0)))


static func quad(size := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
		st.set_uv(c)
		st.add_vertex(Vector3(c.x - 0.5, 0.5 - c.y, 0) * size)
	return st.commit()


## A bird no longer than a hand, wings out along X, flying to +Z: a forked tail, a pale breast.
static func swallow() -> ArrayMesh:
	var l := LowPoly.new()
	var ink := Color(0.09, 0.1, 0.2)
	var pale := Color(0.86, 0.8, 0.7)
	l.ovoid(Vector3(0, 0, 0.02), Vector3(0.07, 0.07, 0.2), ink, pale, 4, 6)
	l.ovoid(Vector3(0, 0.03, 0.2), Vector3(0.055, 0.055, 0.07), ink, Color(0.6, 0.22, 0.12), 3, 5)
	for s: float in [-1.0, 1.0]:
		l.gable(Vector3(s * 0.04, 0.02, 0.1), Vector3(s * 0.04, 0.02, -0.08), Vector3(s * 0.34, 0.03, 0.06), ink.lightened(0.05))
		l.gable(Vector3(s * 0.04, 0.02, -0.02), Vector3(s * 0.34, 0.03, 0.09), Vector3(s * 0.72, 0.02, -0.16), ink)
		l.gable(Vector3(0, 0, -0.12), Vector3(s * 0.05, 0, -0.14), Vector3(s * 0.15, 0, -0.46), ink)
	return l.commit()


func _swarm(b: MapBuilder, mesh: Mesh, look: ShaderMaterial, list: Array, box: AABB, far := 0.0, named := "air") -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	var mid := Vector3.ZERO
	for one: Array in list:
		mid += (one[0] as Vector3) / list.size()
	var whole := AABB(list[0][0] - mid, Vector3.ZERO)
	for n in list.size():
		mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, (list[n][0] as Vector3) - mid))
		mm.set_instance_custom_data(n, Color(list[n][4] if (list[n] as Array).size() > 4 else _rng.randf(), list[n][1], list[n][2], list[n][3]))
		whole = whole.expand((list[n][0] as Vector3) - mid)
	var node := MultiMeshInstance3D.new()
	node.name = named
	node.multimesh = mm
	node.material_override = look
	node.position = mid
	node.custom_aabb = AABB(whole.position + box.position, whole.size + box.size)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = far
	_life(b).add_child(node)


static func look_of(shader: String, kind := -1) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/%s.gdshader" % shader)
	if kind >= 0:
		m.set_shader_parameter("kind", kind)
	return m


## All of it that is one mesh to a region or to a kind, laid down once everything has been said (MapEndins.build).
func _lay_works(b: MapBuilder) -> void:
	var stream := look_of("endins_stream")
	var spill := look_of("endins_spill")
	var cloth := look_of("endins_cloth")
	for all: Array in [[_streams, stream, "water", 0.0], [_spills, spill, "falls", [90.0, 130.0, 0.0][b.quality]], [_cloth, cloth, "cloth", [60.0, 80.0, 110.0][b.quality]]]:
		for i: int in all[0]:
			var mi := MeshInstance3D.new()
			mi.name = "%s%d" % [all[2], i]
			mi.mesh = (all[0][i] as SurfaceTool).commit()
			mi.material_override = all[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if all[3] > 0.0:
				var box := mi.mesh.get_aabb()
				mi.visibility_range_end = float(all[3]) + box.size.length() * 0.35
			_life(b).add_child(mi)
	# By squares of the land, so that what is behind one is not drawn.
	for kind: Array in [[_smokes, 0, AABB(Vector3(-1, 0, -1), Vector3(6, 7, 4)), "smoke"], [_sprays, 1, AABB(Vector3(-2, 0, -2), Vector3(4, 3, 4)), "spray"]]:
		var squares := {}
		for one: Array in kind[0]:
			var key := EndinsLand.region((one[0] as Vector3).x, (one[0] as Vector3).z)
			if not squares.has(key):
				squares[key] = []
			(squares[key] as Array).append(one)
		var look := look_of("endins_air", kind[1])
		for key: int in squares:
			_swarm(b, quad(), look, squares[key], kind[2], [70.0, 100.0, 140.0][b.quality] if kind[1] == 0 else 60.0, kind[3])
	var flies := look_of("endins_air", 2)
	var birds := look_of("endins_flock")
	var bird := swallow()
	for i in EndinsLand.RING:
		var here: Array = []
		var many: int = [16, 30, 46][b.quality]
		for tries in many * 3:
			if here.size() >= many:
				break
			var a := EndinsLand.bearing(i) + _rng.randf_range(-0.46, 0.46)
			var r := _rng.randf_range(48.0, 138.0)
			var x := sin(a) * r
			var z := cos(a) * r
			here.append([Vector3(x, EndinsLand.height(x, z, 0.0) + _rng.randf_range(0.7, 2.6), z), _rng.randf_range(0.16, 0.26), _rng.randf_range(0.8, 2.2), _rng.randf_range(0.35, 0.7)])
		_swarm(b, quad(), flies, here, AABB(Vector3(-3, -1, -3), Vector3(6, 2, 6)), 75.0, "fireflies")
		var flock: Array = []
		var c := EndinsLand.centre(i)
		var home := Vector3(c.x, EndinsLand.level(i), c.y)
		var wide := _rng.randf_range(13.0, 19.0)
		for k in [6, 9, 12][b.quality]:
			flock.append([home, wide * _rng.randf_range(0.8, 1.15), _rng.randf_range(0.5, 0.62), 13.0 + _rng.randf_range(-2.5, 3.5), fposmod(k * 0.027 + (0.5 if k % 3 == 0 else 0.0), 1.0)])
		_swarm(b, bird, birds, flock, AABB(Vector3(-30, 4, -30), Vector3(60, 20, 60)), 130.0, "swallows")


# --- Cloth ------------------------------------------------------------------------------------------------------------

func _hang(st: SurfaceTool, p: Array[Vector3], free: Array[float], tone: Color) -> void:
	var n := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	var own := _rng.randf()
	for k: int in ([0, 1, 2, 0, 2, 3] if p.size() == 4 else [0, 1, 2]):
		st.set_color(tone)
		st.set_uv(Vector2(free[k], own))
		st.set_normal(n)
		st.add_vertex(p[k])


## A line from one place to another, hanging a little, with what was washed on it.
func _washing(b: MapBuilder, a: Vector3, c: Vector3) -> void:
	_strung(b, _p(b, a.x, a.z, a.y), _p(b, c.x, c.z, c.y), false)


## A string of pennants across a street.
func _bunting(b: MapBuilder, a: Vector3, c: Vector3) -> void:
	_strung(b, _p(b, a.x, a.z, a.y), _p(b, c.x, c.z, c.y), true)


func _strung(b: MapBuilder, from: Vector3, to: Vector3, pennants: bool) -> void:
	b.xf = Transform3D(Basis.IDENTITY, (from + to) * 0.5)
	var l := _fine(b)
	l.base = Transform3D.IDENTITY
	var st := _tool_of(_cloth)
	var long := from.distance_to(to)
	var n := int(long / (0.7 if pennants else 1.25))
	var last := from
	for k in n:
		var f := (k + 1.0) / n
		var p := from.lerp(to, f) - Vector3.UP * sin(f * PI) * long * 0.05
		if k % 2 == 1 or n < 8:
			l.prism(last if n < 8 else from.lerp(to, (k - 1.0) / n) - Vector3.UP * sin((k - 1.0) / n * PI) * long * 0.05, p, 0.02, 0.02, 3, OAK_DARK)
		var tone: Color = CLOTHS[_rng.randi() % 4]
		if pennants:
			_hang(st, [last.lerp(p, 0.08), last.lerp(p, 0.92), last.lerp(p, 0.5) - Vector3.UP * 0.62], [0.0, 0.0, 0.8], CLOTHS[k % 4])
		elif k > 0 and k < n - 1 and _rng.randf() < 0.85:
			var tall := _rng.randf_range(0.7, 1.35)
			var a := last.lerp(p, 0.1)
			var c := last.lerp(p, 0.1 + _rng.randf_range(0.5, 0.78))
			var half := Vector3.DOWN * tall * 0.5
			_hang(st, [a, c, c + half, a + half], [0.0, 0.0, 0.45, 0.45], tone)
			_hang(st, [a + half, c + half, c + half * 2.0, a + half * 2.0], [0.45, 0.45, 1.0, 1.0], tone.darkened(0.04))
		last = p
	b.xf = Transform3D.IDENTITY


# --- What people left about ---------------------------------------------------------------------------------------------

## What stands along the walls of each region's level, and on its terraces.
const ABOUT := [
	["sacks", "barrels", "bales", "ladder", "trough", "baskets", "grindstone", "woodpile"],
	["pots", "barrels", "bench", "crates", "pots", "baskets", "woodpile", "vine"],
	["baskets", "nets", "crates", "sacks", "trough", "barrels", "ladder"],
	["jars", "crates", "ladder", "baskets", "woodpile", "barrels", "bench", "grindstone"],
	["baskets", "pots", "bench", "jars", "trough", "vine", "crates"],
	["crates", "chains", "barrels", "ladder", "beams", "crates", "bench"],
]

## Along the walls behind the level that has just been built, wherever there is room.
func _yard(b: MapBuilder) -> void:
	var c := EndinsLand.centre(_r)
	for k in 40:
		var a := TAU * k / 40.0 + _rng.randf_range(-0.03, 0.03)
		var way := Vector2(cos(a), sin(a))
		var r := 19.0
		var high := false
		while r < 30.0:
			r += 0.25
			var p := _f * Vector3(way.y * r, 0, way.x * r)
			if EndinsLand.tier(p.x, p.z) != EndinsLand.YARD:
				high = EndinsLand.tier(p.x, p.z) >= EndinsLand.TERRACE and EndinsLand.height(p.x, p.z, 0.0) > EndinsLand.level(_r) + 2.0
				break
		if not high or _rng.randf() < 0.32 or c == Vector2.INF:
			continue
		var at := way * (r - 1.25)
		if EndinsLand.in_the_way(_r, at.x, at.y, 1.1) or _taken.any(func(t: Vector3) -> bool: return Vector2(t.x - at.x, t.y - at.y).length() < t.z + 1.1):
			continue
		var kinds: Array = ABOUT[_r]
		b.xf = Transform3D(_f.basis * Basis(Vector3.UP, atan2(-way.y, -way.x) + _rng.randf_range(-0.12, 0.12)), _p(b, at.x, at.y))
		_thing(b, kinds[_rng.randi() % kinds.size()])
		_take(at.x, at.y, 1.2)
	b.xf = Transform3D.IDENTITY


## And on the terraces: gardens, wells, benches, what was carried up and never down again.
func _about(b: MapBuilder) -> void:
	for i in EndinsLand.RING:
		_begin(i)
		var kinds: Array = ABOUT[i]
		var had: Array[Vector3] = []
		const MANY := 24
		for tries in 130:
			if had.size() >= MANY:
				break
			var k := 1 + tries % 8
			var a := EndinsLand.bearing(i) + _rng.randf_range(-0.47, 0.47)
			var garden := had.size() % 4 == 1 and i != EndinsLand.WINCH and i != EndinsLand.RICE
			var well := had.size() % 11 == 4 and i != EndinsLand.RICE # (their water is all about them)
			var r := EndinsLand.edge_of(k + 1, a) - (2.5 if garden or well else 1.15)
			var at := Vector3(sin(a) * r, k * EndinsLand.STEP, cos(a) * r)
			if not _on_tread(at.x, at.z, 2.2 if garden or well else 0.75) or had.any(func(o: Vector3) -> bool: return o.distance_to(at) < 7.0) or not b.w.grid.is_free(b.w.grid.to_cell(at)) or _near_a_ward(at, 4.5):
				continue
			had.append(at)
			b.xf = Transform3D(Basis(Vector3.UP, a + PI), at)
			_thing(b, "well" if well else "garden" if garden else str(kinds[_rng.randi() % kinds.size()]))
	b.xf = Transform3D.IDENTITY


func _near_a_ward(at: Vector3, room: float) -> bool:
	var uv := EndinsLand.within(_r, at.x, at.z)
	return EndinsLand.WARDS[_r].any(func(q: Vector3) -> bool: return Vector2(q.x - uv.x, q.y - uv.y).length() < room)


func _sack(b: MapBuilder, u: float, v: float, up := 0.0) -> void:
	b.xf = Transform3D(_f.basis * Basis(Vector3.UP, _rng.randf() * TAU), _p(b, u, v, up))
	_sack_at(_close(b), Vector3.ZERO)
	b.solid(Vector3(0, 0.35, 0), Vector3(0.6, 0.7, 0.6))
	b.xf = Transform3D.IDENTITY


func _sack_at(l: LowPoly, at: Vector3) -> void:
	var tone := Color(0.7, 0.6, 0.42).darkened(_rng.randf() * 0.15)
	l.ovoid(at + Vector3(0, 0.34, 0), Vector3(0.33, 0.4, 0.27), tone, tone.darkened(0.3), 4, 7)
	l.prism(at + Vector3(0, 0.66, 0), at + Vector3(0.03, 0.86, 0), 0.08, 0.15, 6, tone.lightened(0.06))


func _barrel(l: LowPoly, at: Vector3, s := 1.0) -> void:
	l.prism(at, at + Vector3.UP * 0.5 * s, 0.33 * s, 0.42 * s, 10, OAK)
	l.prism(at + Vector3.UP * 0.5 * s, at + Vector3.UP * s, 0.42 * s, 0.33 * s, 10, OAK)
	for y: float in [0.14, 0.82]:
		l.prism(at + Vector3.UP * y * s, at + Vector3.UP * (y + 0.07) * s, 0.385 * s, 0.39 * s, 10, IRON)


func _basket(l: LowPoly, at: Vector3, full: Color) -> void:
	var cane := Color(0.62, 0.46, 0.24)
	l.prism(at, at + Vector3.UP * 0.4, 0.26, 0.36, 9, cane)
	l.prism(at + Vector3.UP * 0.36, at + Vector3.UP * 0.43, 0.39, 0.39, 9, cane.darkened(0.2))
	l.ovoid(at + Vector3.UP * 0.42, Vector3(0.31, 0.16, 0.31), full, full.darkened(0.3), 3, 8)


## One of them, at b.xf, its back to a wall behind -Z.
func _thing(b: MapBuilder, kind: String) -> void:
	var l := _close(b)
	match kind:
		"sacks":
			for k in 5:
				_sack_at(l, Vector3(-0.9 + (k % 3) * 0.66 + (0.33 if k > 2 else 0.0), 0.55 if k > 2 else 0.0, -0.1 + _rng.randf_range(-0.05, 0.05)))
			b.solid(Vector3(-0.2, 0.5, -0.1), Vector3(2.0, 1.0, 0.8))
		"barrels":
			for k in 3:
				_barrel(l, Vector3(-0.9 + k * 0.92, 0, -0.1 + 0.15 * (k % 2)), 1.0 - 0.12 * (k % 2))
			b.solid(Vector3(0, 0.5, 0), Vector3(2.6, 1.0, 0.9))
		"bales":
			var straw := Color(0.8, 0.63, 0.28)
			for k in 4:
				var at := Vector3(-0.75 + (k % 3) * 0.98 if k < 3 else 0.2, 0.3 if k < 3 else 0.88, _rng.randf_range(-0.1, 0.1))
				l.box(at, Vector3(0.92, 0.58, 0.66), straw.darkened(0.08 * (k % 2)), Vector3(0, _rng.randf_range(-6, 6), 0))
				l.box(at, Vector3(0.05, 0.6, 0.68), OAK_DARK, Vector3.ZERO)
			b.solid(Vector3(0.2, 0.5, 0), Vector3(2.9, 1.0, 0.8))
		"ladder":
			for s: float in [-0.26, 0.26]:
				l.prism(Vector3(s, 0, 0.35), Vector3(s, 3.7, -0.72), 0.05, 0.045, 4, OAK)
			for k in 8:
				l.prism(Vector3(-0.27, 0.35 + k * 0.43, 0.35 - (0.35 + k * 0.43) * 0.289), Vector3(0.27, 0.35 + k * 0.43, 0.35 - (0.35 + k * 0.43) * 0.289), 0.028, 0.028, 4, OAK.lightened(0.1))
			_basket(l, Vector3(0.95, 0, 0), Color(0.8, 0.4, 0.14))
			b.solid(Vector3(0.2, 0.5, 0), Vector3(1.4, 1.0, 0.7))
		"trough":
			l.stuff = Grain.STONE
			l.box(Vector3(0, 0.3, 0), Vector3(2.3, 0.6, 0.85), LIME_SHADE)
			l.box(Vector3(0, 0.95, -0.55), Vector3(0.7, 1.9, 0.3), LIME_SHADE.lightened(0.06))
			l.stuff = Grain.PLAIN
			l.prism(Vector3(0, 1.32, -0.42), Vector3(0, 1.26, -0.12), 0.06, 0.05, 6, BRASS)
			_run_water([b.xf * Vector3(-1.0, 0.615, 0), b.xf * Vector3(1.0, 0.615, 0)] as Array[Vector3], 0.62, 0.05)
			_spill(b.xf * Vector3(0, 1.26, -0.1), b.xf * Vector3(0, 0.63, 0.08), 0.12, 0.1)
			b.solid(Vector3(0, 0.4, -0.1), Vector3(2.3, 0.8, 1.0))
		"baskets":
			for k in 4:
				_basket(l, Vector3(-0.95 + k * 0.64, 0, _rng.randf_range(-0.15, 0.2)), [Color(0.92, 0.55, 0.12), Color(0.5, 0.6, 0.2), Color(0.72, 0.16, 0.12), Color(0.5, 0.38, 0.7)][(k + _r) % 4])
			b.solid(Vector3(0, 0.25, 0), Vector3(2.6, 0.5, 0.8))
		"grindstone":
			for s: float in [-1.0, 1.0]:
				l.box(Vector3(s * 0.26, 0.5, 0), Vector3(0.1, 1.1, 0.14), OAK)
				l.box(Vector3(s * 0.26, 0.06, 0), Vector3(0.12, 0.12, 0.9), OAK_DARK)
			l.prism(Vector3(-0.1, 0.95, 0), Vector3(0.1, 0.95, 0), 0.46, 0.46, 14, DRY.lightened(0.2))
			l.prism(Vector3(-0.4, 0.95, 0), Vector3(0.55, 0.95, 0), 0.04, 0.04, 5, IRON)
			_barrel(l, Vector3(1.05, 0, -0.2), 0.8)
			b.solid(Vector3(0.35, 0.6, 0), Vector3(1.9, 1.2, 0.9))
		"woodpile":
			for row in 3:
				for k in 6 - row:
					l.prism(Vector3(-0.85 + k * 0.33 + row * 0.165, 0.17 + row * 0.29, -0.45), Vector3(-0.85 + k * 0.33 + row * 0.165, 0.17 + row * 0.29, 0.4), 0.16, 0.16, 6, OAK.lightened(0.05 + 0.1 * _rng.randf()))
			b.solid(Vector3(0, 0.45, 0), Vector3(2.1, 0.9, 0.9))
		"bench":
			l.box(Vector3(0, 0.46, 0), Vector3(2.0, 0.12, 0.5), LIME)
			for x: float in [-0.75, 0.75]:
				l.box(Vector3(x, 0.22, 0), Vector3(0.22, 0.44, 0.44), TILE.lerp(LIME, 0.2))
			_jar(l, Vector3(1.4, 0, -0.1), 0.7)
			b.solid(Vector3(0.15, 0.3, 0), Vector3(2.6, 0.6, 0.6))
		"pots":
			for k in 4:
				var at := Vector3(-0.95 + k * 0.62, 0, 0.12 * (k % 2))
				l.prism(at, at + Vector3.UP * 0.42, 0.18, 0.28, 8, CLAY.lightened(0.05 * (k % 3)))
				var leaf := Color(0.2, 0.36, 0.13)
				l.ovoid(at + Vector3.UP * 0.62, Vector3(0.32, 0.3, 0.32), leaf, leaf.darkened(0.3), 4, 7)
				for q in 5:
					var t := q * 2.4
					l.ovoid(at + Vector3(cos(t) * 0.26, 0.72 + 0.06 * (q % 2), sin(t) * 0.26), Vector3.ONE * 0.08, [Color(0.86, 0.18, 0.2), Color(0.95, 0.75, 0.8), Color(0.95, 0.6, 0.12)][k % 3], Color(0.5, 0.1, 0.1), 3, 5)
			b.solid(Vector3(0, 0.4, 0), Vector3(2.4, 0.8, 0.7))
		"crates":
			for k in 3:
				var at := Vector3(-0.55 + k * 1.0 if k < 2 else -0.1, 0.4 if k < 2 else 1.2, _rng.randf_range(-0.06, 0.06))
				var turn := Vector3(0, _rng.randf_range(-9, 9), 0)
				l.box(at, Vector3(0.84, 0.78, 0.8), OAK.lightened(0.04 * k), turn)
				for s: float in [-0.34, 0.34]:
					l.box(at + Vector3(0, s, 0), Vector3(0.88, 0.09, 0.84), OAK_DARK, turn)
			b.solid(Vector3(0, 0.8, 0), Vector3(1.9, 1.6, 0.9))
		"vine": # on canes up the wall
			for k in 4:
				l.prism(Vector3(-1.2 + k * 0.8, 0, 0.1), Vector3(-1.2 + k * 0.8, 2.6, -0.5), 0.03, 0.03, 4, OAK)
			for y: float in [1.0, 1.8, 2.5]:
				l.prism(Vector3(-1.3, y, 0.08 - y * 0.22), Vector3(1.3, y, 0.08 - y * 0.22), 0.025, 0.025, 4, OAK)
			for k in 16:
				var x := _rng.randf_range(-1.3, 1.3)
				var y := _rng.randf_range(0.5, 2.6)
				var leaf := Color(0.26, 0.42, 0.13).lerp(Color(0.42, 0.5, 0.16), _rng.randf())
				l.ovoid(Vector3(x, y, 0.16 - y * 0.22), Vector3(0.3, 0.24, 0.13), leaf, leaf.darkened(0.3), 3, 6)
				if k % 4 == 0:
					l.ovoid(Vector3(x, y - 0.26, 0.26 - y * 0.22), Vector3(0.1, 0.17, 0.1), Color(0.32, 0.12, 0.35), Color(0.2, 0.06, 0.24), 4, 6)
			b.solid(Vector3(0, 0.6, -0.4), Vector3(2.5, 1.2, 1.2))
		"nets":
			for s: float in [-1.0, 1.0]:
				l.prism(Vector3(s * 1.2, 0, 0.1), Vector3(s * 1.2, 2.2, 0), 0.06, 0.05, 5, OAK)
			l.prism(Vector3(-1.3, 2.1, 0), Vector3(1.3, 2.1, 0), 0.05, 0.05, 5, OAK)
			for k in 7: # a net put up to dry
				l.prism(Vector3(-1.1 + k * 0.36, 2.1, 0), Vector3(-1.25 + k * 0.42, 0.7, 0.1), 0.016, 0.016, 3, Color(0.6, 0.55, 0.42))
				l.prism(Vector3(1.1 - k * 0.36, 2.1, 0), Vector3(1.25 - k * 0.42, 0.7, 0.1), 0.016, 0.016, 3, Color(0.6, 0.55, 0.42))
			_basket(l, Vector3(0.5, 0, 0.45), Color(0.7, 0.74, 0.78))
			b.solid(Vector3(0, 1.0, -0.45), Vector3(2.7, 2.0, 1.3)) # (back to the wall: no slot behind it)
		"jars":
			for k in 3:
				_jar(l, Vector3(-0.9 + k * 0.92, 0, 0.1 * (k % 2)), 1.0 + 0.25 * (k % 2))
			b.solid(Vector3(0, 0.7, 0), Vector3(2.7, 1.4, 1.0))
		"chains":
			for k in 12: # a heap of it
				var t := k * 2.1
				var at := Vector3(cos(t) * 0.7 * (1.0 - k / 16.0), 0.12 + k * 0.05, sin(t) * 0.45 * (1.0 - k / 16.0))
				l.turned_box(at, Vector3(0.56, 0.13, 0.3), IRON.lightened(0.08 * (k % 3)), Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), t, _rng.randf_range(-0.4, 0.4))))
			b.solid(Vector3(0, 0.35, 0), Vector3(1.8, 0.7, 1.2))
		"beams":
			for k in 5:
				l.box(Vector3(0, 0.14 + (k / 3) * 0.27, -0.35 + (k % 3) * 0.34 + (0.17 if k > 2 else 0.0)), Vector3(3.2, 0.25, 0.28), OAK.darkened(0.08 * (k % 2)), Vector3(0, _rng.randf_range(-2.5, 2.5), 0))
			b.solid(Vector3(0, 0.3, 0), Vector3(3.2, 0.6, 1.1))
		"garden": # a bed or two of what they ate, inside a fence of canes
			for q in 2:
				var x := -1.0 + q * 2.0
				l.box(Vector3(x, 0.06, 0), Vector3(1.5, 0.22, 3.0), Color(0.26, 0.17, 0.1))
				for k in 8:
					var at := Vector3(x + (0.36 if k % 2 else -0.36), 0.2, -1.2 + (k / 2) * 0.8)
					var leaf: Color = [Color(0.3, 0.5, 0.2), Color(0.42, 0.52, 0.24)][q]
					l.ovoid(at + Vector3.UP * 0.12, Vector3(0.28, 0.2, 0.28), leaf, leaf.darkened(0.35), 3, 7)
					if q:
						l.ovoid(at + Vector3(0.1, 0.24, 0.12), Vector3.ONE * 0.1, Color(0.85, 0.2, 0.1), Color(0.5, 0.1, 0.05), 3, 5)
			for k in 9:
				for s: float in [-1.0, 1.0]:
					l.prism(Vector3(s * 2.05, 0, -1.6 + k * 0.4), Vector3(s * 2.05, 0.75 + 0.1 * (k % 2), -1.6 + k * 0.4), 0.03, 0.025, 4, OAK.lightened(0.1))
			for s: float in [-1.0, 1.0]:
				l.prism(Vector3(s * 2.05, 0.55, -1.65), Vector3(s * 2.05, 0.55, 1.65), 0.025, 0.025, 4, OAK)
				b.solid(Vector3(s * 2.05, 0.4, 0), Vector3(0.15, 0.8, 3.3))
		"well":
			l.stuff = Grain.BLOCKS
			l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.85, 0), 1.0, 0.95, 12, LIME_SHADE)
			l.stuff = Grain.PLAIN
			l.prism(Vector3(0, 0.8, 0), Vector3(0, 0.98, 0), 1.12, 1.12, 12, LIME)
			l.prism(Vector3(0, 0.96, 0), Vector3(0, 1.0, 0), 0.78, 0.78, 12, Color(0.05, 0.08, 0.1))
			for s: float in [-1.0, 1.0]:
				l.box(Vector3(s * 0.98, 1.6, 0), Vector3(0.16, 1.5, 0.16), OAK)
				l.box(Vector3(0, 2.72, s * 0.42), Vector3(2.5, 0.1, 0.98), ROOF, Vector3(s * 27.0, 0, 0))
			l.prism(Vector3(-1.0, 1.95, 0), Vector3(1.25, 1.95, 0), 0.12, 0.12, 8, OAK_DARK)
			l.prism(Vector3(0.1, 1.9, 0), Vector3(0.1, 1.2, 0), 0.02, 0.02, 3, OAK_DARK)
			l.prism(Vector3(0.1, 1.0, 0), Vector3(0.1, 1.3, 0), 0.14, 0.18, 8, OAK)
			b.solid(Vector3(0, 0.7, 0), Vector3(2.0, 1.4, 2.0))


# --- The roads -----------------------------------------------------------------------------------------------------------

## The six roads are laid: two courses of kerb, a spine of long flags down the middle worn by wheels, and a gutter stone
## here and there. Between them the earth shows.
func _road_stones(b: MapBuilder) -> void:
	for q in EndinsLand.RING:
		var a0 := TAU * q / EndinsLand.RING
		var on := func(r: float, s: float) -> Vector3:
			var a := a0 - 0.05 * sin(r * 0.05)
			var at := Vector3(sin(a) * r + cos(a) * s, 0, cos(a) * r - sin(a) * s)
			at.y = EndinsLand.height(at.x, at.z, 0.0)
			return at
		var r := EndinsLand.CORE + 1.0
		while r < EndinsLand.EDGE - 3.0:
			var long := _rng.randf_range(1.1, 1.5)
			var p: Vector3 = on.call(r, 0.0)
			var n: Vector3 = on.call(r + long, 0.0)
			var way := (n - p).normalized()
			var side := way.cross(Vector3.UP).normalized()
			var turn := Basis(side, side.cross(way), -way)
			b.xf = Transform3D(Basis.IDENTITY, (p + n) * 0.5)
			var l := _close(b)
			l.base = Transform3D.IDENTITY
			l.stuff = Grain.STONE
			for s: float in [-1.0, 1.0]:
				var k0: Vector3 = on.call(r + long * 0.5, s * (EndinsLand.ROAD_HALF - 0.32))
				l.turned_box(k0, Vector3(0.42, 0.34, long - 0.05), LIME_SHADE.lerp(DRY, _rng.randf() * 0.7), turn)
			for s: float in [-1.0, 0.0, 1.0]:
				if _rng.randf() < 0.13:
					continue
				var f: Vector3 = on.call(r + long * 0.5 + _rng.randf_range(-0.05, 0.05), s * 1.05)
				l.turned_box(f, Vector3(_rng.randf_range(0.86, 1.0), 0.1, long * _rng.randf_range(0.82, 0.96)), LIME_SHADE.lerp(DRY, 0.25 + _rng.randf() * 0.6), turn * Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05)))
			l.stuff = Grain.PLAIN
			r += long
	b.xf = Transform3D.IDENTITY
