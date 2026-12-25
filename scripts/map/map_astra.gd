@tool
class_name MapAstra
extends MapPiece
## Astravale (docs/ASTRAVALE.md): seven pieces of a land that broke, hanging over a sea of cloud, and what
## its vanished people built on them out of porcelain, gold and light. Where everything is comes from
## AstraLand; what turns, floats and shines moves in AstraSights; the bridges of light are LightBridge's.

const PORCELAIN := Color(0.78, 0.76, 0.71)
const IVORY := Color(0.76, 0.7, 0.59)
const SHADE := Color(0.55, 0.5, 0.44)
const GOLD := Color(0.9, 0.64, 0.22)
const DEEP_GOLD := Color(0.6, 0.38, 0.14)
const NIGHT := Color(0.07, 0.19, 0.42)
const DUSK := Color(0.13, 0.36, 0.6)
const ROCK := Color(0.66, 0.57, 0.44)
const DEEP_ROCK := Color(0.42, 0.31, 0.24)
const BASALT := Color(0.25, 0.22, 0.22)
const GLOW := Color(1.0, 0.8, 0.4)
const AMBER := Color(1.0, 0.62, 0.36)
const CYAN := Color(0.36, 0.86, 0.95)
const ROSE := Color(1.0, 0.5, 0.56)

var _rng := RandomNumberGenerator.new()
var _r := 0 # the region being built
var _f := Transform3D() # and its frame


func _init() -> void:
	on_ground = false


func shapes_land() -> bool:
	return true


func land(t: Terrain, _at: Transform3D) -> void:
	t.floating = true
	for i in AstraLand.COUNT:
		t.add_island(AstraLand.REGIONS[i], AstraLand.WOBBLE[i], AstraLand.ROUGH[i])
	# The Foundry works in a pit; the Lake lies in a bowl; the Observatory and the Orrery stand on steps.
	var foundry := AstraLand.REGIONS[AstraLand.FOUNDRY]
	t.terrace(AstraLand.flat(AstraLand.FOUNDRY, 5, 0), 20.0, 27.0, foundry.w - 2.4, foundry.w)
	var lake := AstraLand.REGIONS[AstraLand.LAKE]
	var lake_at := AstraLand.flat(AstraLand.LAKE, AstraLand.LAKE_AT.x, AstraLand.LAKE_AT.y)
	t.terrace(lake_at, AstraLand.LAKE_R - 1.5, AstraLand.LAKE_R + 2.5, lake.w - 0.75, lake.w)
	var tower := AstraLand.flat(AstraLand.OBSERVATORY, AstraLand.TOWER.x, AstraLand.TOWER.y)
	t.terrace(tower, AstraLand.TOWER_R + 2.6, AstraLand.TOWER_R + 8.0, AstraLand.REGIONS[AstraLand.OBSERVATORY].w + 1.6, AstraLand.REGIONS[AstraLand.OBSERVATORY].w)
	t.terrace(Vector2.ZERO, 34.0, 39.0, AstraLand.REGIONS[AstraLand.ORRERY].w - 1.5, AstraLand.REGIONS[AstraLand.ORRERY].w)
	for pair in AstraLand.bridges():
		t.bridge(AstraLand.centre(pair.x), AstraLand.centre(pair.y), 0.8, AstraLand.BRIDGE_HALF)
	for j: Array in AstraLand.JETTIES:
		t.pier(AstraLand.flat(AstraLand.QUAY, j[0].x, j[0].y), AstraLand.flat(AstraLand.QUAY, j[1].x, j[1].y), AstraLand.JETTY_HALF)


func build(b: MapBuilder) -> void:
	if b.is_preview:
		return
	var w: World = b.w
	_rng.seed = 70417
	var sights := AstraSights.new(w)
	w.add_child(sights)
	w.astra_sights = sights
	for i in AstraLand.COUNT:
		w.map_marks.append({"at": AstraLand.centre(i), "name": AstraLand.NAMES[i], "label_offset": 0.0})
	for n in 4:
		w.start_spots.append(_ground(b, AstraLand.spot(AstraLand.QUAY, 14.0 + n * 1.5, -6.0 + n * 4.0)))
	_sea(w)
	for i in AstraLand.COUNT:
		_underside(b, i)
	_far_lands(b)
	_quay(b)
	_orchard(b)
	_lake(b)
	_observatory(b)
	_court(b)
	_foundry(b)
	_orrery(b)
	_bridges(b)
	_ruins(b)
	_groves(b)
	_waters(b)
	_meadows(b)
	_scatter_loot(b)


# --- Common to all -----------------------------------------------------------------------------------

func _begin(i: int) -> void:
	_r = i
	_f = AstraLand.frame(i)


## A place in the region being built: u out, v along, up metres over the ground there.
func _p(b: MapBuilder, u: float, v: float, up := 0.0) -> Vector3:
	var p := _f * Vector3(v, 0, u)
	p.y = b.terrain.ground_height(p.x, p.z) + up
	return p


func _ground(b: MapBuilder, at: Vector3) -> Vector3:
	return Vector3(at.x, b.terrain.ground_height(at.x, at.z), at.z)


func _solid(b: MapBuilder, at: Vector3, r: float, h: float) -> void:
	b.w.add_solid(at + Vector3.UP * h * 0.5, Vector3(r * 2.0, h, r * 2.0))


## Cut crystal, drawn in its own light (crystal.gdshader): one mesh for each call.
func _crystal(b: MapBuilder, l: LowPoly) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = l.commit()
	mi.material_override = MagitechLook.crystal_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.w.add_child(mi)
	return mi


static func fine() -> LowPoly:
	var l := LowPoly.built()
	l.fine = true
	return l


## A swept rib of porcelain through these points, from thick to thin, a line of gold down its spine.
static func rib(l: LowPoly, points: Array, thick: float, thin: float, col: Color, trim := GOLD, sides := 5) -> void:
	var n := points.size() - 1
	for i in n:
		var a := lerpf(thick, thin, float(i) / n)
		var c := lerpf(thick, thin, float(i + 1) / n)
		l.prism(points[i], points[i + 1], a, c, sides, col.darkened(0.05 * (i % 2)))
		if trim.a > 0.0 and i % 2 == 1:
			var along := ((points[i + 1] as Vector3) - (points[i] as Vector3)).normalized()
			l.prism((points[i] as Vector3) - along * 0.07, (points[i] as Vector3) + along * 0.07, a * 1.22, a * 1.22, sides, trim)


## Points of a curve bent through a middle one.
static func bend(a: Vector3, mid: Vector3, c: Vector3, steps := 6) -> Array:
	var out := []
	for i in steps + 1:
		var t := float(i) / steps
		out.append(a.lerp(mid, t).lerp(mid.lerp(c, t), t))
	return out


## Two ribs leaning together over a way: `a` and `c` are their feet.
static func arch(l: LowPoly, a: Vector3, c: Vector3, high: float, thick: float, col := PORCELAIN) -> void:
	var top := (a + c) * 0.5 + Vector3.UP * high
	for foot: Vector3 in [a, c]:
		var out := foot - (a + c) * 0.5
		out.y = 0.0
		rib(l, bend(foot, foot + out * 0.18 + Vector3.UP * high * 0.72, top, 6), thick, thick * 0.4, col)
		l.prism(foot - Vector3.UP * 0.3, foot + Vector3.UP * 0.35, thick * 1.7, thick * 1.35, 6, SHADE)
	MagitechLook.gem(l, top + Vector3.UP * thick * 1.2, Vector3.UP, thick * 4.0, thick * 0.9, GOLD)


## A slender tower or pillar of drums, a ring of gold where they meet.
static func pillar(l: LowPoly, at: Vector3, high: float, r: float, col := PORCELAIN, drums := 3) -> void:
	l.prism(at - Vector3.UP * 0.4, at + Vector3.UP * 0.3, r * 1.6, r * 1.45, 8, SHADE)
	var step := (high - 0.3) / drums
	for k in drums:
		var y := 0.3 + step * k
		var r0 := r * lerpf(1.15, 0.85, float(k) / drums)
		var r1 := r * lerpf(1.15, 0.85, float(k + 1) / drums)
		l.prism(at + Vector3.UP * y, at + Vector3.UP * (y + step), r0, r1, 8, col.darkened(0.04 * (k % 2)))
		l.prism(at + Vector3.UP * (y + step - 0.09), at + Vector3.UP * (y + step + 0.05), r1 * 1.16, r1 * 1.16, 8, GOLD)


## A paved ring or disc on level ground, a pattern of paler and darker stones.
func _paving(b: MapBuilder, l: LowPoly, c: Vector3, r0: float, r1: float, col: Color, other: Color, segments := 32, up := 0.05) -> void:
	for s in segments:
		var a0 := TAU * s / segments
		var a1 := TAU * (s + 1) / segments
		var q: Array[Vector3] = []
		for corner: Vector2 in [Vector2(a0, r0), Vector2(a1, r0), Vector2(a1, r1), Vector2(a0, r1)]:
			var p := c + Vector3(cos(corner.x), 0, sin(corner.x)) * corner.y
			p.y = b.terrain.ground_height(p.x, p.z) + up
			q.append(p)
		var under := (q[0] + q[2]) * 0.5 + Vector3.DOWN * 10.0
		var tone := col if s % 2 == 0 else other
		if r0 > 0.01:
			l._tri(q[0], q[1], q[2], under, tone)
		l._tri(q[0], q[2], q[3], under, tone)


## A line of light let into the ground, following it.
func _inlay(b: MapBuilder, l: LowPoly, points: Array, width: float, col: Color, up := 0.09) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var c: Vector3 = points[i + 1]
		var steps := maxi(1, int(Vector2(c.x - a.x, c.z - a.z).length() / 2.0))
		var side := Vector3(c.z - a.z, 0, a.x - c.x).normalized() * width * 0.5
		for k in steps:
			var p := a.lerp(c, float(k) / steps)
			var q := a.lerp(c, float(k + 1) / steps)
			var corners: Array[Vector3] = [p - side, p + side, q + side, q - side]
			for n in 4:
				corners[n].y = b.terrain.ground_height(corners[n].x, corners[n].z) + up
			var under := (p + q) * 0.5 + Vector3.DOWN * 60.0
			l._tri(corners[0], corners[1], corners[2], under, col)
			l._tri(corners[0], corners[2], corners[3], under, col)


func _inlay_ring(b: MapBuilder, l: LowPoly, c: Vector3, r: float, width: float, col: Color, from := 0.0, to := 1.0, up := 0.09) -> void:
	var points := []
	var steps := maxi(3, int(r * 3.2 * (to - from)))
	for n in steps + 1:
		var a := TAU * lerpf(from, to, float(n) / steps)
		points.append(c + Vector3(cos(a) * r, 0, sin(a) * r))
	_inlay(b, l, points, width, col, up)


## Gold signs of their writing, let into the ground round a circle.
func _signs(b: MapBuilder, l: LowPoly, c: Vector3, r: float, count: int, col: Color, size := 0.7) -> void:
	for n in count:
		var a := TAU * n / count
		var at := c + Vector3(cos(a) * r, 0, sin(a) * r)
		var out := Vector3(cos(a), 0, sin(a)) * size * 0.5
		var side := Vector3(-sin(a), 0, cos(a)) * size * 0.42
		match n % 4:
			0: _inlay(b, l, [at - out, at + out], 0.1, col)
			1: _inlay(b, l, [at - out - side, at + out, at - out + side], 0.09, col)
			2: _inlay(b, l, [at + side, at + out, at - side, at - out, at + side], 0.08, col)
			3: _inlay(b, l, [at - out, at + side * 0.6, at + out], 0.09, col)


## The cloud below.
func _sea(w: World) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(3600, 3600)
	plane.subdivide_width = 40
	plane.subdivide_depth = 40
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position.y = AstraLand.VOID_SEA
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/cloud_sea.gdshader")
	m.set_shader_parameter("clouds", World.CLOUDS)
	mi.material_override = m
	mi.name = "CloudSea"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 200.0
	w.add_child(mi)


## The broken face of a plate: a cliff of pale stone in beds, as tall as a cathedral, and under it the torn root.
func _underside(b: MapBuilder, i: int) -> void:
	var g := AstraLand.REGIONS[i]
	var l := LowPoly.built()
	l.reads = {Grain.STONE: Grain.ROCK, Grain.IRON: Grain.ROCK}
	var glass := LowPoly.new()
	const SIDES := 60
	var depth := 74.0
	var rows := [[1.0, 0.0], [1.012, 0.03], [0.985, 0.045], [1.0, 0.12], [0.965, 0.135], [0.985, 0.23], [0.93, 0.25], [0.93, 0.36], [0.76, 0.46], [0.5, 0.66], [0.22, 0.88], [0.0, 1.0]]
	var rings: Array = []
	for r in rows.size():
		var ring: Array[Vector3] = []
		for s in SIDES:
			var a := TAU * s / SIDES
			var edge := b.terrain.island_edge(i, a)
			var reach: float = edge * float(rows[r][0])
			var y: float = -depth * float(rows[r][1])
			if r > 1 and r < rows.size() - 1:
				var tear := sin(s * 1.2 + i * 1.7) * 0.6 + sin(s * 2.6 + (r / 2) * 2.0) * 0.4
				reach *= 1.0 + tear * (0.018 if r < 7 else 0.09)
				y += tear * depth * (0.008 if r < 7 else 0.04) + _rng.randf_range(-0.4, 0.4)
			var at := Vector3(g.x + cos(a) * reach, 0, g.y + sin(a) * reach)
			var inside := Vector2(g.x + cos(a) * (edge - 3.0), g.y + sin(a) * (edge - 3.0))
			at.y = (b.terrain.ground_height(inside.x, inside.y) - 0.25 if r == 0 else g.w - 0.4) + y
			ring.append(at)
		rings.append(ring)
	for r in rows.size() - 1:
		for s in SIDES:
			var n := (s + 1) % SIDES
			var a: Vector3 = rings[r][s]
			var c: Vector3 = rings[r][n]
			var d: Vector3 = rings[r + 1][n]
			var e: Vector3 = rings[r + 1][s]
			var middle := Vector3(g.x, a.y + (2.0 if r < 2 else 6.0), g.y)
			var tone := (ROCK if r % 4 < 2 else ROCK.lerp(Color(0.74, 0.5, 0.32), 0.55)).lerp(DEEP_ROCK, clampf(float(rows[r + 1][1]) * 1.25 - 0.12, 0.0, 1.0)).lightened(_rng.randf() * 0.08)
			if r == 0:
				tone = b.terrain._tint(a.x, a.z, 0.0, 0.0, INF).lerp(ROCK, 0.25)
			l._tri(a, c, d, middle, tone)
			l._tri(a, d, e, middle, tone.darkened(0.05))
	# Crystal in the wounds, all pointing the way the land is being pulled.
	var light: Color = AstraLand.LIGHTS[i]
	for n in 12:
		var a := _rng.randf() * TAU
		var k := _rng.randf_range(0.3, 0.8)
		var reach := b.terrain.island_edge(i, a) * lerpf(0.98, 0.42, k)
		var at := Vector3(g.x + cos(a) * reach, g.w - depth * k * 0.8, g.y + sin(a) * reach)
		var out := Vector3(cos(a), -0.7 - k, sin(a)).normalized()
		var long := _rng.randf_range(2.5, 7.0)
		MagitechLook.gem(glass, at + out * long * 0.2, out, long, long * 0.13, light.lerp(AMBER, _rng.randf_range(0.2, 0.8)))
	MagitechLook.gem(glass, Vector3(g.x, g.w - depth * 0.98, g.y), Vector3.DOWN, 12.0, 1.5, light.lerp(AMBER, 0.4))
	b.add(l).name = "Root%d" % i
	_crystal(b, glass).name = "RootCrystal%d" % i
	# Stones that broke off the rim and stayed near it.
	var loose := LowPoly.built()
	for n in 13:
		var a := _rng.randf() * TAU
		var reach := b.terrain.island_edge(i, a) + _rng.randf_range(3.0, 9.0)
		var at := Vector3(g.x + cos(a) * reach, g.w + _rng.randf_range(-16.0, -2.0), g.y + sin(a) * reach)
		if _near_way(at, 7.0):
			continue
		var r := _rng.randf_range(0.6, 2.4)
		loose.prism(at, at + Vector3.UP * r * 0.35, r, r * 0.75, 6, b.terrain._tint(g.x, g.y, 0.0, 0.0, INF).darkened(0.12))
		loose.prism(at, at - Vector3(_rng.randf_range(-0.6, 0.6), r * _rng.randf_range(1.2, 2.4), _rng.randf_range(-0.6, 0.6)), r, 0.1, 6, ROCK.darkened(_rng.randf() * 0.25))
	b.add(loose)


## Near a bridge or a jetty: nothing may hang there.
func _near_way(at: Vector3, room: float) -> bool:
	var p := Vector2(at.x, at.z)
	for pair in AstraLand.bridges():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, AstraLand.centre(pair.x), AstraLand.centre(pair.y))) < room:
			return true
	for j: Array in AstraLand.JETTIES:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, AstraLand.flat(0, j[0].x, j[0].y), AstraLand.flat(0, j[1].x, j[1].y))) < room + 7.0:
			return true
	return false


## The rest of the continent, too far to reach: broken lands with their towers still standing.
func _far_lands(b: MapBuilder) -> void:
	for n in 15:
		var a := TAU * n / 15.0 + _rng.randf_range(-0.12, 0.12)
		var far := _rng.randf_range(235.0, 385.0)
		var r := _rng.randf_range(12.0, 36.0)
		var at := Vector3(cos(a) * far, _rng.randf_range(-22.0, 58.0), sin(a) * far)
		var l := LowPoly.built()
		l.reads = {Grain.STONE: Grain.ROCK, Grain.IRON: Grain.ROCK}
		var tone := Color(0.46, 0.55, 0.36).lerp(Color(0.62, 0.62, 0.42), _rng.randf())
		l.prism(at, at + Vector3.UP * r * 0.08, r, r * 0.9, 9, tone.lightened(0.12))
		var stone := ROCK.lerp(Color(0.7, 0.74, 0.78), clampf((far - 235.0) / 220.0, 0.1, 0.7))
		l.prism(at, at - Vector3.UP * r * 0.8, r, r * 0.9, 9, stone)
		l.prism(at - Vector3.UP * r * 0.8, at - Vector3(r * 0.1, r * 2.0, 0), r * 0.9, 0.3, 9, stone.darkened(0.2))
		for k in _rng.randi_range(1, 4):
			var foot := at + Vector3(_rng.randf_range(-0.5, 0.5), 0.06, _rng.randf_range(-0.5, 0.5)) * r
			var high := r * _rng.randf_range(0.5, 1.5)
			l.prism(foot, foot + Vector3.UP * high, r * 0.075, r * 0.045, 6, PORCELAIN.lerp(tone, 0.4))
			l.prism(foot + Vector3.UP * high, foot + Vector3.UP * high * 1.35, r * 0.09, 0.0, 6, (GOLD if k % 2 else DUSK).lerp(tone, 0.2))
		if n % 3 == 0: # half an arch that no longer goes anywhere
			l.base = Transform3D.IDENTITY
			rib(l, bend(at + Vector3(-r * 0.6, 0, 0), at + Vector3(-r * 0.5, r * 1.5, 0), at + Vector3(r * 0.7, r * 1.4, r * 0.2), 7), r * 0.09, r * 0.03, PORCELAIN.lerp(tone, 0.4), GOLD)
		var mi := b.add(l)
		mi.name = "FarLand%d" % n
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _bridges(b: MapBuilder) -> void:
	var all := AstraLand.bridges()
	var decks := b.terrain.bridges()
	for i in all.size():
		var bridge := LightBridge.new(b.w, decks[i], all[i], i)
		b.w.add_child(bridge)
		b.w.light_bridges.append(bridge)
	# Where each meets the land: two horns of porcelain and gold, and a step of stone between.
	for i in all.size():
		var deck: Dictionary = decks[i]
		for end in 2:
			var at2: Vector2 = deck["a"] if end == 0 else deck["b"]
			var into: Vector2 = (deck["along"] as Vector2) * (-1.0 if end == 0 else 1.0)
			var side := Vector3(into.y, 0, -into.x)
			var l := LowPoly.built()
			var at := Vector3(at2.x, float(deck["ya"] if end == 0 else deck["yb"]), at2.y)
			var inward := Vector3(into.x, 0, into.y)
			# The step leans from the bridge's end down (or up) to the ground a little further in: level, its inner
			# edge stood a hand's breadth clear of the ground, and nobody could walk up onto it (LL-091).
			var low := at + inward * 2.5
			low.y = b.terrain.ground_height(low.x, low.z) - 0.03
			var high := at - inward * 0.05 + Vector3.UP * 0.01
			var run := (low - high).normalized()
			var lie := Transform3D(Basis(side, run.cross(side) if run.cross(side).y > 0.0 else side.cross(run), run), (low + high) * 0.5)
			lie.basis = Basis(lie.basis.y.cross(run), lie.basis.y, run)
			l.turned_box(lie.origin - lie.basis.y * 0.17, Vector3(AstraLand.BRIDGE_HALF * 2.0 + 0.6, 0.4, low.distance_to(high)), IVORY.darkened(0.12), lie.basis)
			for s: float in [-1.0, 1.0]:
				var foot := at + side * s * (AstraLand.BRIDGE_HALF + 2.5) + inward * 2.95
				foot.y = b.terrain.ground_height(foot.x, foot.z)
				rib(l, bend(foot, foot + Vector3.UP * 3.6 + side * s * 0.9, foot + Vector3.UP * 5.6 - inward * 2.4 - side * s * 1.9, 7), 0.36, 0.05, PORCELAIN)
				l.prism(foot - Vector3.UP * 0.4, foot + Vector3.UP * 0.4, 0.62, 0.46, 6, SHADE)
				_solid(b, foot, 0.4, 3.0)
				# A curb splays out from the bridge's own to past the horn, so that whoever comes at the way from the
				# side slides on to it: the curb's bare end caught them, and held them there (LL-099).
				var near := at + side * s * (AstraLand.BRIDGE_HALF - 0.3) - inward * 0.35
				var wide := at + side * s * (AstraLand.BRIDGE_HALF + 2.3) + inward * 2.7
				wide.y = maxf(b.terrain.ground_height(wide.x, wide.z), at.y - 0.6)
				var way := (wide - near).normalized()
				var wing := Basis(way.cross(Vector3.UP).normalized(), Vector3.UP, Vector3.ZERO)
				wing.z = wing.x.cross(wing.y)
				var box := Vector3(0.34, 1.0, near.distance_to(wide))
				var mid := (near + wide) * 0.5 + Vector3.UP * 0.12
				l.turned_box(mid, box, PORCELAIN, wing)
				l.turned_box(mid + Vector3.UP * 0.53, Vector3(0.42, 0.08, box.z + 0.04), GOLD, wing)
				b.w.add_ledge(Transform3D(wing, mid), box)
				b.w.grid.block_turned(Transform3D(wing, mid), box)
			# And an apron the width of the splay, so that nobody inside it stands lower than the step.
			var apron := lie.origin + (low - high) * 0.14
			var wide := Vector3(AstraLand.BRIDGE_HALF * 2.0 + 3.0, 0.4, low.distance_to(high) * 0.72)
			l.turned_box(apron - lie.basis.y * 0.19, wide, IVORY.darkened(0.2), lie.basis)
			b.w.add_ledge(Transform3D(lie.basis, apron - lie.basis.y * 0.21), wide)
			b.add(l)
			b.w.add_ledge(Transform3D(lie.basis, lie.origin - lie.basis.y * 0.2), Vector3(AstraLand.BRIDGE_HALF * 2.0, 0.4, low.distance_to(high)))


## Places for things to turn up, spread over every region and well apart.
func _scatter_loot(b: MapBuilder) -> void:
	var w: World = b.w
	for i in AstraLand.COUNT:
		var g := AstraLand.REGIONS[i]
		var wanted := 12
		for tries in 160:
			if wanted <= 0:
				break
			var a := _rng.randf() * TAU
			var d := sqrt(_rng.randf()) * (b.terrain.island_edge(i, a) - 6.0)
			var at := Vector3(g.x + cos(a) * d, 0, g.y + sin(a) * d)
			if not w.grid.is_free(w.grid.to_cell(at)) or b.terrain.ground_height(at.x, at.z) <= 0.0:
				continue
			if w.loot_spots.any(func(o: Vector3) -> bool: return Vector2(o.x - at.x, o.z - at.z).length() < 7.5):
				continue
			w.loot_spots.append(_ground(b, at))
			wanted -= 1


## What grows: each region's own grass, and small lights among it.
func _meadows(b: MapBuilder) -> void:
	var tuft := LowPoly.new()
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var off := Vector3(cos(a), 0, sin(a)) * 0.07
		var side := Vector3(-sin(a), 0, cos(a)) * 0.045
		tuft.gable(off - side, off + side, off * 3.6 + Vector3.UP * (0.4 + 0.12 * (i % 3)), Color(0.72, 0.72, 0.72).lerp(Color.WHITE, 0.5 * (i % 3)))
	var blades := tuft.commit()
	var flowers := LowPoly.new()
	var share: float = [0.4, 0.8, 1.0][clampi(b.quality, 0, 2)]
	for kind: Array in [[AstraLand.ORCHARD, 1000, Color(0.34, 0.54, 0.16), Color(0.62, 0.62, 0.2), ROSE], [AstraLand.LAKE, 800, Color(0.26, 0.52, 0.24), Color(0.5, 0.62, 0.28), Color(0.96, 0.96, 1.0)],
			[AstraLand.OBSERVATORY, 900, Color(0.5, 0.52, 0.22), Color(0.68, 0.6, 0.3), CYAN], [AstraLand.COURT, 900, Color(0.22, 0.48, 0.18), Color(0.4, 0.6, 0.26), Color(1.0, 0.95, 0.8)],
			[AstraLand.QUAY, 460, Color(0.44, 0.52, 0.22), Color(0.66, 0.6, 0.32), GLOW], [AstraLand.FOUNDRY, 420, Color(0.5, 0.42, 0.2), Color(0.62, 0.5, 0.26), AMBER]]:
		_begin(kind[0])
		var g := AstraLand.REGIONS[_r]
		var patches := {}
		for n in int(float(kind[1]) * share):
			var a := _rng.randf() * TAU
			var d := sqrt(_rng.randf()) * (b.terrain.island_edge(_r, a) - 1.6)
			var at := Vector3(g.x + cos(a) * d, 0, g.y + sin(a) * d)
			if not b.w.grid.is_free(b.w.grid.to_cell(at)) or b._is_indoors(at):
				continue
			var local := _f.affine_inverse() * at
			if not _grows(local.z, local.x):
				continue
			at.y = b.terrain.ground_height(at.x, at.z) - 0.02
			if n % 9 == 0: # a small light on a stalk
				var top := at + Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf_range(0.35, 0.7), 0)
				MagitechLook.gem(flowers, top, Vector3(0.2, 1, 0.1), 0.26, 0.05, (kind[4] as Color).lerp(Color.WHITE, _rng.randf() * 0.4), 4)
				flowers.prism(at, top, 0.012, 0.01, 3, (kind[2] as Color).darkened(0.2))
				continue
			var key := Vector2i(floori(at.x / 24.0), floori(at.z / 24.0))
			if not patches.has(key):
				patches[key] = [[], PackedColorArray()]
			var s := _rng.randf_range(0.9, 1.8)
			(patches[key][0] as Array).append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.3), s)), at))
			patches[key][1] = (patches[key][1] as PackedColorArray) + PackedColorArray([(kind[2] as Color).lerp(kind[3], _rng.randf())])
		for key: Vector2i in patches:
			var list: Array[Transform3D] = []
			list.assign(patches[key][0])
			var node := Crops.plant(blades, list, patches[key][1])
			Crops.seen_to(node, [50.0, 68.0, 88.0][b.quality] * b.sight)
			b.w.add_child(node)
	_crystal(b, flowers)


## Not on paving, nor in water, nor on the works.
func _grows(u: float, v: float) -> bool:
	match _r:
		AstraLand.QUAY: return Vector2(u, v).length() > 18.0
		AstraLand.ORCHARD: return Vector2(u - 4.0, v).length() > 6.6
		AstraLand.LAKE: return Vector2(u - AstraLand.LAKE_AT.x, v).length() > AstraLand.LAKE_R + 1.4
		AstraLand.OBSERVATORY: return Vector2(u - AstraLand.TOWER.x, v).length() > AstraLand.TOWER_R + 3.0
		AstraLand.COURT: return absf(v) > 3.2 or u < -9.5
		AstraLand.FOUNDRY: return Vector2(u, v).length() > 32.0
	return false


## What time and the wild have done with the open land: pieces of wall and arch, columns lying where they fell,
## and the pale bones of the rock coming through. Cover, to whoever fights there.
func _ruins(b: MapBuilder) -> void:
	for i in AstraLand.RING:
		_begin(i)
		var l := LowPoly.built()
		var g := AstraLand.REGIONS[i]
		var placed: Array[Vector3] = []
		for tries in 260:
			if placed.size() >= 15:
				break
			var a := _rng.randf() * TAU
			var edge := b.terrain.island_edge(i, a)
			var d := _rng.randf_range(31.0, edge - 5.0) if edge > 37.0 else 0.0
			var at := Vector3(g.x + cos(a) * d, 0, g.y + sin(a) * d)
			var local := _f.affine_inverse() * at
			if d <= 0.0 or AstraLand.in_the_way(i, local.z, local.x, 2.6) or not b.w.grid.is_free(b.w.grid.to_cell(at)):
				continue
			if placed.any(func(o: Vector3) -> bool: return Vector2(o.x - at.x, o.z - at.z).length() < 9.0):
				continue
			at = _ground(b, at)
			placed.append(at)
			var turn := Basis(Vector3.UP, _rng.randf() * TAU)
			match placed.size() % 5:
				0: # an arch still up
					arch(l, _ground(b, at + turn.x * 2.6), _ground(b, at - turn.x * 2.6), _rng.randf_range(5.0, 7.5), 0.36)
					for s: float in [-1.0, 1.0]:
						_solid(b, _ground(b, at + turn.x * 2.6 * s), 0.5, 4.0)
				1: # a column down, its drums apart
					for k in 4:
						var p := _ground(b, at + turn.z * (k * 1.75 - 2.6) + turn.x * 0.2 * (k % 2))
						l.prism(p + turn.z * -0.72 + Vector3.UP * 0.5, p + turn.z * 0.72 + Vector3.UP * (0.5 - 0.06 * (k % 2)), 0.62, 0.6, 9, PORCELAIN.darkened(0.06 * (k % 2)))
					b.w.add_solid_xf(Transform3D(turn, at + Vector3.UP * 0.6), Vector3(1.4, 1.2, 7.0))
				2, 3: # the rock itself
					for k in _rng.randi_range(2, 4):
						var p := _ground(b, at + Vector3(_rng.randf_range(-1.6, 1.6), 0, _rng.randf_range(-1.6, 1.6)))
						var r := _rng.randf_range(0.9, 2.1)
						var lean := Vector3(_rng.randf_range(-0.4, 0.4), 1, _rng.randf_range(-0.4, 0.4))
						l.prism(p - Vector3.UP * 0.8, p + lean * r * _rng.randf_range(0.7, 1.5), r * 1.15, r * 0.66, 6, ROCK.lightened(_rng.randf() * 0.12))
					_solid(b, at, 1.9, 2.6)
				4: # a corner of a wall, to stand behind
					for s: Array in [[turn.x, turn.z, 5.0, 2.1], [turn.z, turn.x, 3.4, 1.3]]:
						var along: Vector3 = s[0]
						var p := _ground(b, at + along * float(s[2]) * 0.5)
						var wall := Basis(along, Vector3.UP, along.cross(Vector3.UP))
						l.turned_box(p + Vector3.UP * float(s[3]) * 0.5, Vector3(s[2], float(s[3]) + 0.6, 0.7), IVORY.darkened(0.05), wall)
						l.turned_box(p + Vector3.UP * (float(s[3]) + 0.36) - along * 0.5, Vector3(float(s[2]) * 0.7, 0.22, 0.86), DUSK, wall)
						b.w.add_solid_xf(Transform3D(wall, p + Vector3.UP * float(s[3]) * 0.5), Vector3(s[2], float(s[3]) + 0.4, 0.8))
		b.add(l) # (no name: StaticBatch leaves what is named alone, LL-121)


static var _grown := {}

## The trees that came back: `gold`, a white birch whose leaves are always turning; `bloom`, a low tree under a
## weight of blossom; `spire`, a cypress.
static func grown(kind: String) -> ArrayMesh:
	if _grown.has(kind):
		return _grown[kind]
	var l := LowPoly.built()
	var r := RandomNumberGenerator.new()
	r.seed = hash(kind)
	var bark := Color(0.82, 0.78, 0.7) if kind == "gold" else Color(0.36, 0.25, 0.2)
	match kind:
		"spire":
			l.prism(Vector3(0, -0.3, 0), Vector3(0, 0.8, 0), 0.16, 0.13, 6, bark)
			var rings := [[0.25, 0.3], [0.7, 0.62], [1.9, 0.74], [3.3, 0.66], [4.8, 0.5], [6.2, 0.29], [7.7, 0.0]]
			for k in rings.size() - 1: # each length of it a little out of line with the last
				var bow := Vector3(sin(k * 2.1), 0, cos(k * 1.7)) * 0.06
				l.prism(Vector3(0, rings[k][0], 0) + bow, Vector3(0, rings[k + 1][0], 0) - bow, rings[k][1], rings[k + 1][1], 8, Color(0.07, 0.2, 0.11).lerp(Color(0.2, 0.38, 0.17), k / 5.0).darkened(0.12 * (k % 2)))
		"gold":
			l.prism(Vector3(0, -0.3, 0), Vector3(0.15, 2.8, 0.1), 0.19, 0.13, 6, bark)
			l.prism(Vector3(0.15, 2.8, 0.1), Vector3(0.0, 5.0, 0.0), 0.13, 0.05, 6, bark.darkened(0.08))
			for k in 6:
				var a := TAU * k / 6.0
				var high := 3.0 + (k % 3) * 0.95
				var out := 1.15 - (k % 3) * 0.24
				var tone := Color(0.9, 0.62, 0.14).lerp(Color(0.94, 0.78, 0.3), r.randf())
				l.ovoid(Vector3(cos(a) * out, high, sin(a) * out), Vector3(1.1, 0.8, 1.1) * r.randf_range(0.8, 1.1), tone, tone.darkened(0.28), 4, 7)
			l.ovoid(Vector3(0, 5.3, 0), Vector3(0.95, 0.95, 0.95), Color(0.97, 0.82, 0.36), Color(0.8, 0.55, 0.14), 4, 7)
		_:
			l.prism(Vector3(0, -0.3, 0), Vector3(-0.2, 1.5, 0.1), 0.26, 0.17, 6, bark)
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				l.prism(Vector3(-0.2, 1.4, 0.1), Vector3(cos(a) * 1.3, 2.7, sin(a) * 1.3), 0.14, 0.07, 5, bark)
			for k in 7:
				var a := TAU * k / 6.0
				var out := 1.5 if k < 6 else 0.0
				var tone := Color(0.98, 0.72, 0.74).lerp(Color(1.0, 0.9, 0.86), r.randf())
				l.ovoid(Vector3(cos(a) * out, 3.0 + 0.35 * (k % 2) + (0.6 if k == 6 else 0.0), sin(a) * out), Vector3(1.25, 0.82, 1.25) * r.randf_range(0.85, 1.12), tone, tone.darkened(0.22), 4, 7)
	_grown[kind] = l.commit()
	return _grown[kind]


## Groves over the open land, each region's own.
func _groves(b: MapBuilder) -> void:
	const GROWS := {AstraLand.QUAY: [["spire", 20], ["gold", 6]], AstraLand.ORCHARD: [["bloom", 40], ["gold", 10]], AstraLand.LAKE: [["bloom", 14], ["gold", 26]],
		AstraLand.OBSERVATORY: [["spire", 42]], AstraLand.COURT: [["bloom", 18], ["spire", 26]], AstraLand.FOUNDRY: [["gold", 20], ["spire", 5]]}
	for i: int in GROWS:
		_begin(i)
		var g := AstraLand.REGIONS[i]
		var taken: Array[Vector2] = []
		for kind: Array in GROWS[i]:
			var list: Array[Transform3D] = []
			var tints := PackedColorArray()
			var clump := Vector2.INF
			for tries in int(kind[1]) * 14:
				if list.size() >= int(kind[1]):
					break
				var at2: Vector2
				if clump == Vector2.INF or list.size() % 5 == 0:
					var a := _rng.randf() * TAU
					at2 = Vector2(g.x, g.y) + Vector2(cos(a), sin(a)) * _rng.randf_range(27.0, b.terrain.island_edge(i, a) - 2.5)
				else:
					at2 = clump + Vector2(_rng.randf_range(-6.5, 6.5), _rng.randf_range(-6.5, 6.5))
				var at := Vector3(at2.x, 0, at2.y)
				var local := _f.affine_inverse() * at
				if AstraLand.past_rim(i, at.x, at.z) > -2.2 or Vector2(local.z, local.x).length() < 25.0 or AstraLand.in_the_way(i, local.z, local.x, 2.2):
					continue
				if not b.w.grid.is_free(b.w.grid.to_cell(at)) or b._is_indoors(at) or taken.any(func(o: Vector2) -> bool: return o.distance_to(at2) < 3.1):
					continue
				taken.append(at2)
				clump = at2
				at = _ground(b, at)
				var s := _rng.randf_range(0.85, 1.4)
				list.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.9, 1.2), s)), at))
				tints.append(Color.WHITE.darkened(_rng.randf() * 0.14))
				_solid(b, at, 0.42, 3.4)
			var node := Crops.plant(grown(kind[0]), list, tints, true)
			node.name = "Grove_%s_%d" % [kind[0], i]
			node.set_meta(Models.PLACES, list)
			b.w.add_child(node)


## The springs still run: off the hills, over the grass and down the broken faces into the cloud.
const FALLS := [[AstraLand.ORCHARD, 28.0, 2.6], [AstraLand.ORCHARD, 152.0, 1.7], [AstraLand.LAKE, 152.0, 4.2], [AstraLand.LAKE, 205.0, 2.6], [AstraLand.LAKE, -14.0, 3.0],
	[AstraLand.OBSERVATORY, 150.0, 3.2], [AstraLand.OBSERVATORY, 208.0, 2.0], [AstraLand.OBSERVATORY, 52.0, 2.4], [AstraLand.COURT, 209.0, 3.4], [AstraLand.COURT, 20.0, 2.4],
	[AstraLand.FOUNDRY, 151.0, 2.0], [AstraLand.QUAY, 208.0, 3.4], [AstraLand.QUAY, 152.0, 2.2]] # region, degrees round from straight out, width
func _waters(b: MapBuilder) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var banks := LowPoly.built()
	for f: Array in FALLS:
		_begin(f[0])
		var out := (_f.basis * Vector3(sin(deg_to_rad(f[1])), 0, cos(deg_to_rad(f[1])))).normalized()
		var side := Vector3(out.z, 0, -out.x)
		var c := Vector3(AstraLand.REGIONS[_r].x, 0, AstraLand.REGIONS[_r].y)
		var edge := b.terrain.island_edge(_r, atan2(out.z, out.x))
		var wide: float = f[2]
		var rows: Array = [] # middle, half width, metres along, falling, left
		for k in 9:
			var at := _ground(b, c + out * (edge - 11.0 + k * 1.35))
			at.y += 0.07
			rows.append([at + side * sin(k * 0.8) * 0.5, wide * lerpf(0.28, 0.5, k / 8.0), k * 1.35, 0.0, smoothstep(0.0, 0.25, k / 8.0)])
		var brink: Vector3 = rows[8][0]
		for k in 9:
			var t := (k + 1) / 9.0
			rows.append([brink + out * (0.9 + 2.6 * sqrt(t)) + Vector3.DOWN * (0.25 + 62.0 * t * t), wide * lerpf(0.52, 1.25, t), 12.0 + 62.0 * t, minf(1.0, t * 5.0), 1.0 - smoothstep(0.45, 1.0, t)])
		for k in rows.size() - 1:
			var q := [[rows[k], 0.0], [rows[k], 1.0], [rows[k + 1], 1.0], [rows[k + 1], 0.0]]
			for n: int in [0, 1, 2, 0, 2, 3]:
				var row: Array = q[n][0]
				st.set_color(Color(row[3], 0, 0, row[4]))
				st.set_uv(Vector2(q[n][1], row[2]))
				st.add_vertex((row[0] as Vector3) + side * (float(q[n][1]) * 2.0 - 1.0) * float(row[1]))
		for k in 10: # stones it runs between
			var at := _ground(b, c + out * (edge - 11.0 + _rng.randf_range(0.0, 9.5)) + side * (wide * 0.5 + _rng.randf_range(0.1, 0.6)) * (1.0 if k % 2 else -1.0))
			var r := _rng.randf_range(0.18, 0.5)
			banks.prism(at - Vector3.UP * 0.2, at + Vector3.UP * r * 0.8, r, r * 0.6, 6, ROCK.lightened(_rng.randf() * 0.15))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/skyfall.gdshader")
	look.set_shader_parameter("clouds", World.CLOUDS)
	mi.material_override = look
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Skyfalls"
	b.w.add_child(mi)
	b.add(banks)


# --- The Sky Quay: docks for ships that sailed the air -----------------------------------------------

func _quay(b: MapBuilder) -> void:
	_begin(AstraLand.QUAY)
	var w: World = b.w
	var l := LowPoly.built()
	var s := LowPoly.built()
	var glass := LowPoly.new()
	var mid := _p(b, 0, 0)
	_paving(b, l, mid, 0.0, 5.0, IVORY, IVORY.darkened(0.06), 24)
	_paving(b, l, mid, 5.0, 8.0, SHADE, PORCELAIN.darkened(0.1), 24)
	_paving(b, l, mid, 15.0, 17.0, SHADE, SHADE.darkened(0.07), 40)
	_inlay_ring(b, s, mid, 5.0, 0.14, GLOW)
	_inlay_ring(b, s, mid, 8.1, 0.14, GLOW)
	_signs(b, s, mid, 6.5, 16, GLOW)
	for turn: float in [-0.5, 0.0, 0.5]:
		var way := Vector3(sin(turn), 0, cos(turn))
		_inlay(b, s, [_f * (way * 8.2), _f * (way * 26.0)], 0.22, GLOW)
	# The mooring mast: every ship of the air came in to it.
	var mast := _p(b, AstraLand.MAST.x, AstraLand.MAST.y)
	for k in 5:
		var a := TAU * k / 5.0
		var foot := mast + Vector3(cos(a) * 2.6, 0, sin(a) * 2.6)
		rib(l, bend(foot, mast + Vector3(cos(a) * 0.6, 9.0, sin(a) * 0.6), mast + Vector3(cos(a) * 0.35, 27.0, sin(a) * 0.35), 9), 0.42, 0.13, PORCELAIN)
	l.prism(mast + Vector3.UP * 14.0, mast + Vector3.UP * 14.5, 1.7, 1.7, 12, GOLD)
	l.prism(mast + Vector3.UP * 26.4, mast + Vector3.UP * 27.0, 0.9, 1.3, 10, GOLD)
	MagitechLook.gem(glass, mast + Vector3.UP * 30.0, Vector3.UP, 5.4, 1.1, GLOW)
	w.add_glow(mast + Vector3.UP * 30.0, GLOW, 11.0)
	_solid(b, mast, 2.2, 8.0)
	b.w.astra_sights.spin_rings(mast + Vector3.UP * 21.0, [[4.4, 0.13, 0.25], [3.3, 0.1, -0.4]], GOLD)
	# The three jetties, their edges lit, a horn at each end.
	for n in AstraLand.JETTIES.size():
		var line: Array = AstraLand.JETTIES[n]
		var a := AstraLand.flat(AstraLand.QUAY, line[0].x, line[0].y)
		var e := AstraLand.flat(AstraLand.QUAY, line[1].x, line[1].y)
		_jetty(b, l, s, a, e)
	# Cranes that never stopped: their arms go on turning (AstraSights).
	for at: Vector2 in [Vector2(23, 9.5), Vector2(14, -25.5), Vector2(20, -12)]:
		var foot := _p(b, at.x, at.y)
		pillar(l, foot, 8.5, 0.75, PORCELAIN, 3)
		_solid(b, foot, 0.9, 8.0)
		w.astra_sights.add_crane(foot + Vector3.UP * 8.8, _rng.randf() * TAU)
	# The harbourmaster's hall on one side, the open vaults of the warehouses on the other.
	_arcade(b, l, glass, -7.0, -22.5, 5, 1.0)
	_arcade(b, l, glass, -7.0, 22.5, 5, -1.0)
	for n in 16: # freight nobody came back for
		var u := _rng.randf_range(-4.0, 24.0)
		var v := _rng.randf_range(-27.0, 27.0)
		if AstraLand.in_the_way(_r, u, v, 1.4) or Vector2(u - 9, v).length() < 5.0 or Vector2(u, v).length() < 8.5:
			continue
		var at := _p(b, u, v)
		var size := _rng.randf_range(0.9, 1.5)
		var yaw := _rng.randf_range(0, 90)
		l.box(at + Vector3.UP * size * 0.5, Vector3(size, size, size * 1.25), NIGHT.lerp(DUSK, _rng.randf()), Vector3(0, yaw, 0))
		l.box(at + Vector3.UP * size * 0.5, Vector3(size * 1.04, size * 0.16, size * 1.3), GOLD, Vector3(0, yaw, 0))
		l.box(at + Vector3.UP * size * 1.0, Vector3(size * 0.3, 0.08, size * 1.3), GOLD, Vector3(0, yaw, 0))
		_solid(b, at, size * 0.55, size)
	# Two ships of theirs, still tied up, their sails gone to glass.
	_sky_ship(b, _f * Vector3(9.0, 0.6, 42.0), _f.basis.z, 1.0)
	_sky_ship(b, _f * Vector3(-29.0, 1.6, 44.0), (_f.basis * Vector3(-0.5, 0, 0.86)).normalized(), 0.82)
	b.add(l)
	b.shine(s)
	_crystal(b, glass)
	w.pois.append(mid)
	_lamps(b, [Vector2(4, 10.5), Vector2(4, -10.5), Vector2(-13, 9), Vector2(-13, -9), Vector2(25, 5.0), Vector2(25, -5.0)], GLOW)


func _jetty(b: MapBuilder, l: LowPoly, s: LowPoly, a: Vector2, e: Vector2) -> void:
	var along2 := (e - a).normalized()
	var along := Vector3(along2.x, 0, along2.y)
	var side := Vector3(along.z, 0, -along.x)
	var turn := Basis(side, Vector3.UP, along)
	var y := AstraLand.REGIONS[AstraLand.QUAY].w
	var half := AstraLand.JETTY_HALF
	var long := a.distance_to(e)
	var from := Vector3(a.x, y, a.y)
	var parts := int(long / 2.6)
	for n in parts:
		var at := from + along * (long * (n + 0.5) / parts)
		l.turned_box(at + Vector3.DOWN * 0.18, Vector3(half * 2.0, 0.42, long / parts - 0.05), IVORY.darkened(0.05 * (n % 2)), turn)
	b.w.add_ledge(Transform3D(turn, from + along * long * 0.5 + Vector3.DOWN * 0.19), Vector3(half * 2.0, 0.44, long))
	for g: float in [-1.0, 1.0]:
		l.turned_box(from + along * long * 0.5 + side * g * half + Vector3.DOWN * 0.06, Vector3(0.24, 0.5, long), GOLD, turn)
		_line(s, from + along * 6.0 + side * g * (half - 0.35) + Vector3.UP * 0.06, from + along * long + side * g * (half - 0.35) + Vector3.UP * 0.06, 0.1, GLOW)
		var tip := from + along * long + side * g * (half - 0.1)
		rib(l, bend(tip + Vector3.DOWN * 1.6 - along * 1.2, tip + along * 1.8 + Vector3.UP * 0.5, tip + along * 0.6 + Vector3.UP * 3.6, 6), 0.32, 0.05, PORCELAIN)
	# The brackets that hold it out from the rock.
	for k in 3:
		var at := from + along * (long * (0.36 + k * 0.24)) + Vector3.DOWN * 0.3
		rib(l, bend(at, at + Vector3.DOWN * (6.0 - k), from + along * (long * 0.2) + Vector3.DOWN * (9.0 - k), 5), 0.3, 0.5, SHADE, Color(0, 0, 0, 0))


static func _line(l: LowPoly, a: Vector3, c: Vector3, width: float, col: Color) -> void:
	var side := Vector3(c.z - a.z, 0, a.x - c.x).normalized() * width * 0.5
	var under := (a + c) * 0.5 + Vector3.DOWN * 50.0
	l._tri(a - side, a + side, c + side, under, col)
	l._tri(a - side, c + side, c - side, under, col)


## A row of pointed arches with a vault of ribs over them, open on every side.
func _arcade(b: MapBuilder, l: LowPoly, glass: LowPoly, u: float, v: float, bays: int, open: float) -> void:
	const BAY := 4.2
	const DEEP := 7.4
	var long := bays * BAY
	for n in bays + 1:
		var x := u - long * 0.5 + n * BAY
		var a := _p(b, x, v - DEEP * 0.5 * open)
		var c := _p(b, x, v + DEEP * 0.5 * open)
		arch(l, a, c, 6.4, 0.34)
		for foot: Vector3 in [a, c]:
			_solid(b, foot, 0.45, 4.0)
		if n < bays:
			var top := _p(b, x, v, 6.4)
			var next := _p(b, x + BAY, v, 6.4)
			l.prism(top, next, 0.13, 0.13, 5, GOLD)
			for g: float in [-1.0, 1.0]: # panes of night-blue enamel between the ribs, one in three missing
				if (n + int(g) + 7) % 3 == 0:
					continue
				var low := _p(b, x + 0.3, v + g * DEEP * 0.42, 4.9)
				var low2 := _p(b, x + BAY - 0.3, v + g * DEEP * 0.42, 4.9)
				l.gable(low, low2, next + Vector3.DOWN * 0.15, NIGHT.lightened(0.05))
				l.gable(low, next + Vector3.DOWN * 0.15, top + Vector3.DOWN * 0.15, NIGHT)
		if n > 0 and n < bays:
			MagitechLook.gem(glass, _p(b, x, v, 5.3), Vector3.DOWN, 0.9, 0.17, GLOW)
	b._indoors.append(_box_round(b, u, v, long, DEEP))


func _box_round(b: MapBuilder, u: float, v: float, long: float, deep: float) -> Rect2:
	var out := Rect2(AstraLand.flat(_r, u, v), Vector2.ZERO)
	for c: Vector2 in [Vector2(long, deep), Vector2(-long, deep), Vector2(long, -deep), Vector2(-long, -deep)]:
		out = out.expand(AstraLand.flat(_r, u + c.x * 0.5, v + c.y * 0.5))
	return out


## Posts with a crystal held over them, and the light they throw.
func _lamps(b: MapBuilder, places: Array, col: Color, high := 3.0) -> void:
	var l := LowPoly.built()
	var glass := LowPoly.new()
	for at: Vector2 in places:
		var foot := _p(b, at.x, at.y)
		rib(l, bend(foot, foot + Vector3.UP * high * 0.7 + _f.basis.x * 0.5, foot + Vector3.UP * high, 4), 0.16, 0.07, PORCELAIN)
		l.prism(foot - Vector3.UP * 0.2, foot + Vector3.UP * 0.25, 0.34, 0.26, 6, GOLD)
		MagitechLook.gem(glass, foot + Vector3.UP * (high + 0.45), Vector3.UP, 0.95, 0.19, col)
		b.w.add_glow(foot + Vector3.UP * (high + 0.45), col, 2.2)
		b.w.add_lamp(foot + Vector3.UP * (high + 0.4), col, 1.5, 13.0, 1.3)
		_solid(b, foot, 0.22, 2.4)
	b.add(l)
	_crystal(b, glass)


## A ship of theirs: a long porcelain hull like a seed, a gold keel, and three glass sails.
func _sky_ship(b: MapBuilder, at: Vector3, along: Vector3, size: float) -> void:
	var l := LowPoly.built()
	var glass := LowPoly.new()
	var side := Vector3.UP.cross(along).normalized()
	var turn := Transform3D(Basis(side, Vector3.UP, along) * size, at)
	l.base = turn
	glass.base = turn
	var ribs := [[-11.0, 0.3, 1.9], [-8.0, 1.8, 0.7], [-3.5, 2.7, 0.1], [2.0, 2.8, 0.0], [7.0, 2.0, 0.4], [10.5, 0.9, 1.2], [13.5, 0.06, 2.4]]
	for i in ribs.size() - 1:
		var a: Array = ribs[i]
		var c: Array = ribs[i + 1]
		for k in 6: # the hull, below the deck
			var t0 := PI + PI * k / 6.0
			var t1 := PI + PI * (k + 1) / 6.0
			var p := Vector3(cos(t0) * a[1], sin(t0) * a[1] * 0.9 + a[2], a[0])
			var q := Vector3(cos(t1) * a[1], sin(t1) * a[1] * 0.9 + a[2], a[0])
			var p2 := Vector3(cos(t0) * c[1], sin(t0) * c[1] * 0.9 + c[2], c[0])
			var q2 := Vector3(cos(t1) * c[1], sin(t1) * c[1] * 0.9 + c[2], c[0])
			var middle := Vector3(0, 1.0 + (a[2] + c[2]) * 0.5, (a[0] + c[0]) * 0.5)
			var tone := PORCELAIN.darkened(0.04 * ((k + i) % 2)) if k != 2 and k != 3 else NIGHT
			l._tri(p, q, q2, middle, tone)
			l._tri(p, q2, p2, middle, tone)
		l._tri(Vector3(-a[1], a[2], a[0]), Vector3(a[1], a[2], a[0]), Vector3(c[1], c[2], c[0]), Vector3(0, -20, a[0]), IVORY.darkened(0.12))
		l._tri(Vector3(-a[1], a[2], a[0]), Vector3(c[1], c[2], c[0]), Vector3(-c[1], c[2], c[0]), Vector3(0, -20, a[0]), IVORY.darkened(0.12))
		for g: float in [-1.0, 1.0]:
			l.prism(Vector3(g * a[1], a[2] + 0.1, a[0]), Vector3(g * c[1], c[2] + 0.1, c[0]), 0.14, 0.14, 4, GOLD)
	rib(l, bend(Vector3(0, 1.6, 12.5), Vector3(0, 2.4, 18.0), Vector3(0, 6.2, 18.6), 6), 0.35, 0.04, GOLD, Color(0, 0, 0, 0))
	for mast: Vector2 in [Vector2(-5.0, 9.0), Vector2(1.0, 12.0), Vector2(6.5, 8.0)]:
		rib(l, bend(Vector3(0, 0.0, mast.x), Vector3(0, mast.y * 0.6, mast.x + 1.6), Vector3(0, mast.y, mast.x - 1.0), 5), 0.22, 0.05, GOLD, Color(0, 0, 0, 0))
		for g: float in [-1.0, 1.0]: # a sail like a fin of glass, each side
			var foot := Vector3(0, 1.4, mast.x)
			var tip := Vector3(0, mast.y, mast.x - 1.0)
			var out := Vector3(g * mast.y * 0.42, mast.y * 0.62, mast.x - 3.4)
			glass.gable(foot, out, tip, CYAN.lerp(AMBER, 0.35))
			glass.gable(foot, Vector3(g * mast.y * 0.2, 1.8, mast.x - 3.0), out, AMBER.darkened(0.1))
	MagitechLook.gem(glass, Vector3(0, 1.9, -10.5), Vector3(0, 0.4, -1), 3.0, 0.6, GLOW)
	b.add(l).name = "SkyShip"
	_crystal(b, glass).name = "SkyShipSails"
	b.w.add_glow(turn * Vector3(0, 1.9, -11.0), GLOW, 5.0)


# --- The Singing Orchard ------------------------------------------------------------------------------

## A tree of crystal: a porcelain trunk grown in a twist, its crown a cluster of long stones (`glass`, a
## mesh of its own, for it can burst).
static func tree(l: LowPoly, glass: LowPoly, at: Vector3, high: float, hue: Color, r: RandomNumberGenerator) -> void:
	var lean := Vector3(r.randf_range(-0.5, 0.5), 0, r.randf_range(-0.5, 0.5))
	var top := at + Vector3.UP * high * 0.55 + lean
	rib(l, bend(at - Vector3.UP * 0.3, at + Vector3.UP * high * 0.3 - lean * 0.8, top, 5), high * 0.05, high * 0.026, PORCELAIN)
	for k in 3:
		var a := TAU * k / 3.0 + r.randf()
		rib(l, bend(at + Vector3(cos(a), -0.15, sin(a)) * high * 0.13, at + Vector3(cos(a), 0.9, sin(a)) * high * 0.05, at + Vector3.UP * high * 0.12, 3), 0.05, 0.1, PORCELAIN, Color(0, 0, 0, 0), 4)
	var arms := 5
	for k in arms:
		var a := TAU * k / arms + r.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var tip := top + out * high * r.randf_range(0.2, 0.3) + Vector3.UP * high * r.randf_range(0.05, 0.22)
		rib(l, bend(top, top + out * high * 0.16, tip, 3), high * 0.022, high * 0.012, GOLD, Color(0, 0, 0, 0), 4)
		for g in 3:
			var way := (out * r.randf_range(0.2, 1.0) + Vector3.UP * r.randf_range(-0.2, 1.0) + Vector3(-out.z, 0, out.x) * r.randf_range(-0.8, 0.8)).normalized()
			MagitechLook.gem(glass, tip + way * high * 0.07, way, high * r.randf_range(0.16, 0.27), high * 0.036, hue.lerp(ROSE if g == 1 else CYAN, r.randf() * 0.5), 5)
	MagitechLook.gem(glass, top + Vector3.UP * high * 0.2, Vector3.UP, high * 0.5, high * 0.06, hue, 5)


func _orchard(b: MapBuilder) -> void:
	_begin(AstraLand.ORCHARD)
	var w: World = b.w
	var l := LowPoly.built()
	var s := LowPoly.built()
	var glass := LowPoly.new()
	var mid := _p(b, 4, 0)
	# The rows: five arcs round the pavilion where the wind was tuned. Each tree is its own, for it can burst.
	for row in 4:
		var r := 11.0 + row * 6.4
		var many := int(TAU * r / 6.6)
		for n in many:
			var a := TAU * n / many + row * 0.4
			var u := 4.0 + cos(a) * r
			var v := sin(a) * r
			if Vector2(u, v).length() > 30.0 or AstraLand.in_the_way(_r, u, v, 1.5):
				continue
			var at := _p(b, u, v)
			var high := _rng.randf_range(4.4, 6.6)
			var hue := AMBER.lerp(CYAN, _rng.randf()) if n % 3 else ROSE
			var crown := LowPoly.built()
			crown.base = Transform3D(Basis.IDENTITY, -at)
			tree(l, crown, at, high, hue, _rng)
			var leaves := MeshInstance3D.new()
			leaves.mesh = crown.commit()
			leaves.material_override = MagitechLook.crystal_material()
			leaves.position = at
			leaves.name = "Crown"
			leaves.visibility_range_end = 170.0
			leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.add_child(leaves)
			w.astra_trees.append({"at": at, "high": high, "hue": hue, "crown": leaves, "back_at": 0.0})
			_solid(b, at, 0.4, 3.4)
	# The pavilion: a ring of ribs leaning in to hold a bell of glass that nobody rings.
	_paving(b, l, mid, 0.0, 6.0, IVORY, PORCELAIN.darkened(0.08), 24, 0.07)
	_inlay_ring(b, s, mid, 6.2, 0.16, AMBER, 0.0, 1.0, 0.12)
	_signs(b, s, mid, 4.9, 12, AMBER, 0.6)
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var foot := mid + Vector3(cos(a) * 5.4, 0, sin(a) * 5.4)
		foot = _ground(b, foot)
		rib(l, bend(foot, mid + Vector3(cos(a) * 6.6, 6.0, sin(a) * 6.6), mid + Vector3(cos(a) * 1.1, 8.6, sin(a) * 1.1), 7), 0.27, 0.08, PORCELAIN)
		_solid(b, foot, 0.34, 3.6)
	l.prism(mid + Vector3.UP * 8.4, mid + Vector3.UP * 8.9, 1.5, 1.2, 12, GOLD)
	MagitechLook.gem(l, mid + Vector3.UP * 10.0, Vector3.UP, 3.2, 0.4, GOLD)
	for k in 9:
		var a := TAU * k / 9.0
		var hang := mid + Vector3(cos(a) * 0.9, 8.2, sin(a) * 0.9)
		var long := 1.2 + 0.5 * sin(k * 2.1)
		MagitechLook.gem(glass, hang + Vector3.DOWN * long * 0.7, Vector3.DOWN, long, 0.13, AMBER.lerp(CYAN, k / 9.0))
	# Runnels of light between the rows, as water would have run.
	for k in 5:
		var a := -1.15 + k * 0.575
		_inlay(b, s, [_f * Vector3(sin(a) * 6.6, 0, 4.0 + cos(a) * 6.6), _f * Vector3(sin(a * 1.15) * 28.0, 0, 3.0 + cos(a * 1.15) * 27.0)], 0.2, AMBER.darkened(0.1))
	b.add(l)
	b.shine(s)
	_crystal(b, glass)
	w.pois.append(mid)
	_lamps(b, [Vector2(-7, 6.5), Vector2(-7, -6.5), Vector2(14, 8.0), Vector2(20, -11.0), Vector2(-3, 20), Vector2(-3, -20)], AMBER, 2.6)


# --- The Mirror Lake ----------------------------------------------------------------------------------

func _lake(b: MapBuilder) -> void:
	_begin(AstraLand.LAKE)
	var w: World = b.w
	var l := LowPoly.built()
	var s := LowPoly.built()
	var mid := _p(b, AstraLand.LAKE_AT.x, AstraLand.LAKE_AT.y)
	var top := mid.y + AstraLand.LAKE_TOP
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = AstraLand.LAKE_R + 0.9
	disc.bottom_radius = AstraLand.LAKE_R + 0.9
	disc.height = 0.02
	disc.radial_segments = 48
	disc.rings = 1
	water.mesh = disc
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/mirror_lake.gdshader")
	look.set_shader_parameter("clouds", World.CLOUDS)
	look.set_shader_parameter("centre", mid)
	look.set_shader_parameter("reach", AstraLand.LAKE_R)
	look.render_priority = -1
	water.material_override = look
	water.position = Vector3(mid.x, top, mid.z)
	water.name = "MirrorLake"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(water)
	w.astra_lake = Vector3(mid.x, top, mid.z)
	# A colonnade round it, half of it gone, its lintels still in the air where they broke.
	for k in 22:
		var a := TAU * k / 22.0
		var u := AstraLand.LAKE_AT.x + cos(a) * (AstraLand.LAKE_R + 4.6)
		var v := AstraLand.LAKE_AT.y + sin(a) * (AstraLand.LAKE_R + 4.6)
		if AstraLand.in_the_way(_r, u, v, 0.9):
			continue
		var at := _p(b, u, v)
		var broken := k % 5 == 2
		var high := 3.0 if broken else 6.6
		pillar(l, at, high, 0.42, PORCELAIN, 2 if broken else 3)
		_solid(b, at, 0.55, high)
		if not broken and (k + 1) % 5 != 2:
			var a2 := TAU * (k + 0.5) / 22.0
			var beam := _p(b, AstraLand.LAKE_AT.x + cos(a2) * (AstraLand.LAKE_R + 4.6), AstraLand.LAKE_AT.y + sin(a2) * (AstraLand.LAKE_R + 4.6))
			var y := at.y + 7.1 + _rng.randf_range(0.0, 1.1)
			var tangent := (_f.basis * Vector3(cos(a2), 0, -sin(a2))).normalized()
			l.turned_box(Vector3(beam.x, y, beam.z), Vector3(5.2, 0.55, 0.9), IVORY, Basis(tangent, Vector3.UP, tangent.cross(Vector3.UP)).rotated(tangent, _rng.randf_range(-0.12, 0.12)))
	# The stones over the water, each a jump above the last.
	var bottom := LowPoly.built()
	for n in AstraLand.LAKE_STONES.size():
		var q := AstraLand.LAKE_STONES[n]
		var at := _f * Vector3(q.y, 0, q.x)
		at.y = top + q.z
		l.prism(at + Vector3.DOWN * 0.45, at, q.w * 0.94, q.w, 14, IVORY)
		l.prism(at + Vector3.DOWN * 0.6, at + Vector3.DOWN * 0.42, q.w * 1.03, q.w * 1.03, 14, GOLD)
		bottom.prism(at + Vector3.DOWN * 0.6, at + Vector3.DOWN * (1.8 + q.w * 0.5), q.w * 0.8, 0.1, 9, ROCK)
		w.add_ledge(Transform3D(Basis.IDENTITY, at + Vector3.DOWN * 0.24), Vector3(q.w * 1.55, 0.48, q.w * 1.55))
		w.add_ledge(Transform3D(Basis(Vector3.UP, PI * 0.25), at + Vector3.DOWN * 0.25), Vector3(q.w * 1.5, 0.48, q.w * 1.5))
		var ring := []
		for k in 25:
			ring.append(at + Vector3(cos(TAU * k / 24.0) * q.w * 0.72, 0.03, sin(TAU * k / 24.0) * q.w * 0.72))
		for k in 24:
			_line(s, ring[k], ring[k + 1], 0.13, CYAN)
	# Reeds of glass at the water's edge.
	var glass := LowPoly.new()
	for n in 60:
		var a := _rng.randf() * TAU
		var r := AstraLand.LAKE_R + _rng.randf_range(-1.2, 1.6)
		var u := AstraLand.LAKE_AT.x + cos(a) * r
		var v := AstraLand.LAKE_AT.y + sin(a) * r
		if AstraLand.in_the_way(_r, u, v, 0.4):
			continue
		var at := _p(b, u, v)
		var way := Vector3(_rng.randf_range(-0.25, 0.25), 1, _rng.randf_range(-0.25, 0.25))
		MagitechLook.gem(glass, at + Vector3.UP * 0.4, way, _rng.randf_range(0.9, 1.9), 0.06, CYAN.lerp(AMBER, _rng.randf() * 0.6), 4)
	_inlay_ring(b, s, _p(b, -22, 0), 3.4, 0.14, CYAN)
	b.add(l)
	b.add(bottom)
	b.shine(s)
	_crystal(b, glass)
	w.pois.append(_p(b, -22, 0))
	_lamps(b, [Vector2(-17.5, 6), Vector2(-17.5, -6), Vector2(27, 9), Vector2(27, -13), Vector2(4, 28), Vector2(8, -28)], CYAN, 2.8)


# --- The Observatory ----------------------------------------------------------------------------------

func _observatory(b: MapBuilder) -> void:
	_begin(AstraLand.OBSERVATORY)
	var w: World = b.w
	var l := LowPoly.built()
	var s := LowPoly.built()
	var glass := LowPoly.new()
	var foot := _p(b, AstraLand.TOWER.x, AstraLand.TOWER.y)
	var r := AstraLand.TOWER_R
	_paving(b, l, foot, 0.0, 3.2, DUSK, NIGHT, 16)
	_paving(b, l, foot, 3.2, r + 2.4, IVORY, PORCELAIN.darkened(0.09), 32)
	_inlay_ring(b, s, foot, 3.2, 0.16, CYAN)
	_inlay_ring(b, s, foot, r + 2.2, 0.16, CYAN)
	_signs(b, s, foot, 5.6, 12, CYAN, 0.8)
	# Ten great ribs, open between: from the ground through both floors to the crown.
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		var out := Vector3(cos(a), 0, sin(a))
		var at := foot + out * r
		rib(l, bend(at, at + out * 1.6 + Vector3.UP * 11.0, foot + out * (r + 0.4) + Vector3.UP * 20.5, 9), 0.55, 0.3, PORCELAIN)
		rib(l, bend(foot + out * (r + 0.4) + Vector3.UP * 20.5, foot + out * (r + 2.6) + Vector3.UP * 25.0, foot + out * (r - 0.6) + Vector3.UP * 30.0, 6), 0.3, 0.04, PORCELAIN)
		l.prism(at - Vector3.UP * 0.4, at + Vector3.UP * 0.5, 0.95, 0.75, 7, SHADE)
		_solid(b, at, 0.6, 8.0)
		if k % 2 == 0: # tall panes of enamel between some of them
			var a2 := TAU * (k + 1.5) / 10.0
			var o2 := Vector3(cos(a2), 0, sin(a2))
			for band: Vector2 in [Vector2(3.4, 8.8), Vector2(11.4, 18.4)]:
				var c0 := foot + out * (r + 0.55) + Vector3.UP * band.x
				var c1 := foot + o2 * (r + 0.55) + Vector3.UP * band.x
				var c2 := foot + o2 * (r + 0.7) + Vector3.UP * band.y
				var c3 := foot + out * (r + 0.7) + Vector3.UP * band.y
				l.gable(c0, c1, c2, NIGHT)
				l.gable(c0, c2, c3, NIGHT.lightened(0.06))
				l.prism(c0, c1, 0.09, 0.09, 4, GOLD)
				l.prism(c2, c3, 0.09, 0.09, 4, GOLD)
	# The floors, each with the well through its middle.
	for high: float in AstraLand.TOWER_FLOORS:
		const PARTS := 12
		for k in PARTS:
			var a := TAU * (k + 0.5) / PARTS
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var inner := AstraLand.WELL_R + 0.5
			var wide := 2.0 * tan(PI / PARTS) * (r + 0.3)
			var narrow := 2.0 * tan(PI / PARTS) * inner
			var at := foot + Vector3.UP * high
			var q0 := at + out * inner - side * narrow * 0.5
			var q1 := at + out * inner + side * narrow * 0.5
			var q2 := at + out * (r + 0.3) + side * wide * 0.5
			var q3 := at + out * (r + 0.3) - side * wide * 0.5
			var down := Vector3.DOWN * 0.4
			var tone := IVORY if k % 2 == 0 else PORCELAIN.darkened(0.07)
			l._tri(q0, q1, q2, at + down * 9.0 + out * 3.0, tone)
			l._tri(q0, q2, q3, at + down * 9.0 + out * 3.0, tone)
			l._tri(q0 + down, q1 + down, q2 + down, at + Vector3.UP * 9.0, SHADE.darkened(0.2))
			l._tri(q0 + down, q2 + down, q3 + down, at + Vector3.UP * 9.0, SHADE.darkened(0.2))
			l.turned_box((q2 + q3) * 0.5 + down * 0.5, Vector3(wide, 0.5, 0.25), GOLD, Basis(side, Vector3.UP, side.cross(Vector3.UP)))
			l.turned_box((q0 + q1) * 0.5 + down * 0.5, Vector3(narrow, 0.5, 0.2), GOLD, Basis(side, Vector3.UP, side.cross(Vector3.UP)))
			var mean := (inner + r + 0.3) * 0.5
			w.add_ledge(Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)), at + out * mean + Vector3.DOWN * 0.2), Vector3(wide * 0.9, 0.4, r + 0.3 - inner))
		var points := []
		for k in 33:
			points.append(foot + Vector3(cos(TAU * k / 32.0) * 3.4, high + 0.04, sin(TAU * k / 32.0) * 3.4))
		for k in 32:
			_line(s, points[k], points[k + 1], 0.14, CYAN)
	# A low parapet round the top, broken where the view is best.
	for k in 12:
		if k % 3 == 1:
			continue
		var a := TAU * (k + 0.5) / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var at := foot + out * (r + 0.1) + Vector3.UP * (AstraLand.TOWER_FLOORS[1] + 0.45)
		var turn := Basis(side, Vector3.UP, side.cross(Vector3.UP))
		l.turned_box(at, Vector3(4.2, 0.9, 0.3), PORCELAIN, turn)
		l.turned_box(at + Vector3.UP * 0.5, Vector3(4.3, 0.14, 0.42), GOLD, turn)
		w.add_ledge(Transform3D(turn, at), Vector3(4.2, 0.9, 0.3))
	# The great glass over it, that still follows the star.
	w.astra_sights.add_telescope(foot + Vector3.UP * (AstraLand.TOWER_FLOORS[1] + 11.5))
	w.astra_sights.add_well(foot, AstraLand.WELL_R, AstraLand.TOWER_FLOORS[1] + 1.4)
	w.astra_well = foot
	# Its garden: dials that read the sky, each in a ring of its own.
	for dial: Vector2 in [Vector2(-7, 19), Vector2(-8, -19), Vector2(20, 9), Vector2(22, -8)]:
		if AstraLand.in_the_way(_r, dial.x, dial.y, 1.0):
			continue
		var at := _p(b, dial.x, dial.y)
		l.prism(at - Vector3.UP * 0.3, at + Vector3.UP * 0.7, 1.7, 1.45, 10, PORCELAIN)
		l.prism(at + Vector3.UP * 0.7, at + Vector3.UP * 0.85, 1.55, 1.55, 10, GOLD)
		w.astra_sights.spin_rings(at + Vector3.UP * 2.7, [[1.6, 0.07, 0.5], [1.2, 0.06, -0.8], [0.8, 0.05, 1.1]], GOLD)
		MagitechLook.gem(glass, at + Vector3.UP * 2.7, Vector3.UP, 0.9, 0.26, CYAN)
		_solid(b, at, 1.4, 1.4)
	for n in 26: # blades of night-blue crystal in the grass
		var u := _rng.randf_range(-22, 28)
		var v := _rng.randf_range(-28, 28)
		if Vector2(u, v).length() > 28.0 or AstraLand.in_the_way(_r, u, v, 0.8) or Vector2(u - 7, v).length() < 13.0:
			continue
		var at := _p(b, u, v)
		for k in 3:
			MagitechLook.gem(glass, at + Vector3(_rng.randf_range(-0.4, 0.4), 0.3, _rng.randf_range(-0.4, 0.4)), Vector3(_rng.randf_range(-0.4, 0.4), 1, _rng.randf_range(-0.4, 0.4)), _rng.randf_range(0.8, 1.8), 0.12, DUSK.lerp(CYAN, _rng.randf_range(0.3, 0.9)), 5)
	b.add(l)
	b.shine(s)
	_crystal(b, glass)
	w.pois.append(foot)
	w.perches.append(foot + Vector3.UP * 32.0)
	_lamps(b, [Vector2(-12, 7), Vector2(-12, -7), Vector2(22, 0), Vector2(3, 21), Vector2(3, -21)], CYAN, 2.8)
	for high: float in [0.0] + AstraLand.TOWER_FLOORS:
		w.add_lamp(foot + Vector3.UP * (high + 2.2), CYAN, 1.6, 14.0, 1.2)


# --- The Sleeping Court -------------------------------------------------------------------------------

func _court(b: MapBuilder) -> void:
	_begin(AstraLand.COURT)
	var w: World = b.w
	var l := LowPoly.built()
	var s := LowPoly.built()
	var glass := LowPoly.new()
	# The avenue, and a floor for each file of the guard.
	for k in 13:
		var u := -8.0 + k * 2.6
		for g: float in [-1.0, 1.0]:
			var at := _p(b, u, g * 1.3, 0.02)
			l.turned_box(at, Vector3(2.4, 0.14, 2.45), IVORY.darkened(0.05 * ((k + int(g)) % 2 + 1)), _f.basis)
	_inlay(b, s, [_p(b, -9, 2.75), _p(b, 26, 2.75)], 0.14, Color(0.62, 1.0, 0.78))
	_inlay(b, s, [_p(b, -9, -2.75), _p(b, 26, -2.75)], 0.14, Color(0.62, 1.0, 0.78))
	# The guard, drawn up in files. Some only sleep, and step down (AstraWar.arrival).
	var ranks: Array[Transform3D] = []
	for file: float in [-21.0, -14.5, -8.0, 8.0, 14.5, 21.0]:
		for k in 6:
			var u := -9.0 + k * 6.2
			if Vector2(u, file).length() > 29.5 or AstraLand.in_the_way(_r, u, file, 0.7):
				continue
			var at := _p(b, u, file)
			var look := _f.basis * Vector3(-signf(file), 0, 0) # across the avenue, at whoever walks it
			w.astra_statues.append({"at": at, "step": at + look * 1.9, "stands": true})
			ranks.append(Transform3D(Basis(Vector3.UP, atan2(look.x, look.z) + PI), at + Vector3.UP * 0.45))
			_solid(b, at, 0.8, 2.4)
			l.prism(at - Vector3.UP * 0.3, at + Vector3.UP * 0.35, 1.05, 0.95, 8, SHADE)
			l.prism(at + Vector3.UP * 0.35, at + Vector3.UP * 0.45, 1.0, 1.0, 8, GOLD)
	var guard := MultiMeshInstance3D.new()
	guard.multimesh = MultiMesh.new()
	guard.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	guard.multimesh.mesh = AstraModels.statue_mesh()
	guard.multimesh.instance_count = ranks.size()
	for k in ranks.size():
		guard.multimesh.set_instance_transform(k, ranks[k])
	guard.set_meta(Models.PLACES, ranks)
	guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(guard)
	w.astra_guard = guard
	# At the head of the avenue, the one they were all drawn up for: a queen in porcelain, forty feet of her,
	# seated, her face worn away.
	var seat := _p(b, 29.0, 0)
	var turn := Transform3D(_f.basis.rotated(Vector3.UP, PI), seat)
	l.base = turn
	glass.base = turn
	l.box(Vector3(0, 1.4, -1.2), Vector3(8.4, 2.8, 5.0), SHADE)
	l.box(Vector3(0, 0.5, 1.8), Vector3(7.4, 1.0, 3.0), SHADE.lightened(0.08))
	l.box(Vector3(0, 7.2, -3.2), Vector3(6.4, 9.0, 1.0), NIGHT)
	for g: float in [-1.0, 1.0]:
		rib(l, bend(Vector3(g * 3.2, 2.0, -3.2), Vector3(g * 5.6, 10.0, -3.4), Vector3(g * 2.0, 15.0, -3.2), 7), 0.5, 0.08, GOLD, Color(0, 0, 0, 0))
		l.prism(Vector3(g * 1.1, 3.1, 1.6), Vector3(g * 1.1, 3.5, -1.0), 0.8, 1.0, 7, PORCELAIN) # a thigh
		l.prism(Vector3(g * 1.1, 3.1, 1.6), Vector3(g * 1.25, 0.4, 2.0), 0.75, 0.6, 7, PORCELAIN.darkened(0.05))
		rib(l, bend(Vector3(g * 1.7, 8.0, -1.4), Vector3(g * 3.2, 5.8, -0.6), Vector3(g * 2.0, 4.2, 1.3), 5), 0.55, 0.36, PORCELAIN)
	l.prism(Vector3(0, 3.2, -1.2), Vector3(0, 6.0, -1.4), 1.5, 1.1, 9, PORCELAIN)
	l.prism(Vector3(0, 6.0, -1.4), Vector3(0, 8.3, -1.4), 1.1, 1.7, 9, IVORY)
	l.prism(Vector3(0, 5.8, -1.4), Vector3(0, 6.15, -1.4), 1.25, 1.25, 9, GOLD)
	l.prism(Vector3(0, 8.3, -1.4), Vector3(0, 9.3, -1.4), 0.55, 0.45, 7, PORCELAIN)
	l.ovoid(Vector3(0, 10.4, -1.3), Vector3(1.0, 1.35, 1.1), PORCELAIN, SHADE, 7, 10)
	for k in 7:
		var a := lerpf(-1.1, 1.1, k / 6.0)
		rib(l, bend(Vector3(sin(a) * 0.9, 11.2, -1.6), Vector3(sin(a) * 2.2, 12.6 + cos(a), -1.9), Vector3(sin(a) * 2.9, 12.4 + cos(a) * 2.4, -1.8), 4), 0.15, 0.02, GOLD, Color(0, 0, 0, 0), 4)
	MagitechLook.gem(glass, Vector3(0, 5.2, 1.7), Vector3.UP, 2.2, 0.55, Color(0.62, 1.0, 0.78))
	l.base = Transform3D.IDENTITY
	glass.base = Transform3D.IDENTITY
	w.add_glow(turn * Vector3(0, 5.2, 1.7), Color(0.62, 1.0, 0.78), 5.0)
	w.add_solid_xf(turn.translated_local(Vector3(0, 6, -1.0)), Vector3(8.4, 12, 6.0))
	# Hedges of pale leaf, cut square long ago and let go since.
	for g: float in [-1.0, 1.0]:
		for k in 5:
			var u := -6.0 + k * 6.2
			var v := g * 27.0
			if Vector2(u, v).length() > 31.0 or AstraLand.in_the_way(_r, u, v, 1.2):
				continue
			var at := _p(b, u, v)
			l.turned_box(at + Vector3.UP * 0.7, Vector3(1.3, 1.6, 4.4), Color(0.3, 0.48, 0.44), _f.basis)
			l.turned_box(at + Vector3.UP * 1.6, Vector3(1.0, 0.5, 3.8), Color(0.42, 0.6, 0.52), _f.basis.rotated(Vector3.UP, 0.05))
			w.add_solid_xf(Transform3D(_f.basis, at + Vector3.UP * 0.7), Vector3(1.3, 1.6, 4.4))
	b.add(l)
	b.shine(s)
	_crystal(b, glass)
	w.pois.append(_p(b, 0, 0))
	_lamps(b, [Vector2(-10, 5.5), Vector2(-10, -5.5), Vector2(6.5, 4.6), Vector2(6.5, -4.6), Vector2(19, 4.6), Vector2(19, -4.6)], Color(0.62, 1.0, 0.78), 3.2)


# --- The Rune Foundry ---------------------------------------------------------------------------------

func _foundry(b: MapBuilder) -> void:
	_begin(AstraLand.FOUNDRY)
	var w: World = b.w
	var l := LowPoly.built()
	var s := LowPoly.built()
	var glass := LowPoly.new()
	var ember := Color(1.0, 0.56, 0.24)
	# The anvil under each hammer: a disc of gold let into basalt, and the frame the hammer hangs in.
	for n in AstraLand.HAMMERS.size():
		var h := AstraLand.HAMMERS[n]
		var at := _p(b, h.x, h.y)
		var great := n == 0
		_paving(b, l, at, 0.0, h.z * 0.62, DEEP_GOLD, GOLD.darkened(0.2), 16, 0.06)
		_paving(b, l, at, h.z * 0.62, h.z, BASALT.darkened(0.2), BASALT, 20, 0.05)
		_inlay_ring(b, s, at, h.z, 0.17, ember, 0.0, 1.0, 0.11)
		_signs(b, s, at, h.z * 0.82, 14 if great else 8, ember, 0.6)
		var high := 15.0 if great else 9.0
		var legs := 6 if great else 4
		for k in legs:
			var a := TAU * (k + 0.5) / legs
			var out := Vector3(cos(a), 0, sin(a))
			var foot := _ground(b, at + out * (h.z + (2.4 if great else 1.2)))
			rib(l, bend(foot, at + out * (h.z + (3.4 if great else 1.6)) + Vector3.UP * high * 0.65, at + out * 0.7 + Vector3.UP * high, 7), 0.5 if great else 0.3, 0.14, BASALT.lightened(0.12), GOLD)
			l.prism(foot - Vector3.UP * 0.4, foot + Vector3.UP * 0.5, 0.9 if great else 0.55, 0.7 if great else 0.42, 6, DEEP_GOLD)
			_solid(b, foot, 0.6 if great else 0.4, 4.0)
		l.prism(at + Vector3.UP * (high - 0.3), at + Vector3.UP * (high + 0.4), 1.4 if great else 0.9, 1.1 if great else 0.7, 10, GOLD)
	# The floors that move: beds of dark slats with the light running along them.
	for belt: Array in AstraLand.BELTS:
		var a: Vector2 = belt[0]
		var e: Vector2 = belt[1]
		var long := a.distance_to(e)
		var along := (e - a).normalized()
		var slats := int(long / 1.1)
		var run := (_f.basis * Vector3(along.y, 0, along.x)).normalized()
		var turn := Basis(Vector3.UP.cross(run), Vector3.UP, run)
		for k in slats:
			var q := a + along * (long * (k + 0.5) / slats)
			l.turned_box(_p(b, q.x, q.y, 0.0), Vector3(AstraLand.BELT_HALF * 2.0, 0.16, 0.95), Color(0.16, 0.14, 0.2).lightened(0.05 * (k % 2)), turn)
		for g: float in [-1.0, 1.0]:
			var off := Vector2(-along.y, along.x) * g * (AstraLand.BELT_HALF + 0.1)
			_inlay(b, s, [_p(b, a.x + off.x, a.y + off.y), _p(b, e.x + off.x, e.y + off.y)], 0.16, ember, 0.14)
		w.astra_sights.add_belt(b.terrain, _p(b, a.x, a.y), _p(b, e.x, e.y), AstraLand.BELT_HALF)
	# Channels of poured light from the furnaces to the great anvil, and the furnaces at the back.
	for place: Vector2 in [Vector2(30, 0), Vector2(27, 21), Vector2(27, -21)]:
		if Vector2(place.x, place.y).length() > 33.5:
			place = place.normalized() * 31.5
		var at := _p(b, place.x, place.y)
		var face := (_f.basis * Vector3(-place.y, 0, -place.x)).normalized()
		var turn := Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), at)
		l.base = turn
		s.base = turn
		l.prism(Vector3(0, -0.4, 0), Vector3(0, 5.2, 0), 2.7, 2.1, 9, BASALT)
		l.prism(Vector3(0, 5.2, 0), Vector3(0, 12.0, -0.4), 1.3, 0.8, 8, BASALT.lightened(0.08))
		for y: float in [2.0, 5.1, 8.4, 11.8]:
			var r := 2.62 if y < 3.0 else 2.2 if y < 6.0 else 1.12 if y < 9.0 else 0.9
			l.prism(Vector3(0, y, 0), Vector3(0, y + 0.22, 0), r, r, 9, GOLD)
		for g: float in [-1.0, 1.0]:
			rib(l, bend(Vector3(g * 1.0, 0, 2.6), Vector3(g * 1.5, 2.6, 2.5), Vector3(0, 3.6, 2.35), 4), 0.18, 0.08, GOLD, Color(0, 0, 0, 0), 4)
		s.prism(Vector3(0, 0.1, 2.3), Vector3(0, 2.7, 2.15), 0.85, 0.5, 6, ember)
		l.base = Transform3D.IDENTITY
		s.base = Transform3D.IDENTITY
		_solid(b, at, 2.3, 6.0)
		w.add_glow(at + face * 3.0 + Vector3.UP * 1.5, ember, 6.0)
		w.add_lamp(at + face * 3.2 + Vector3.UP * 1.6, ember, 2.2, 15.0, 1.2)
		var to := _p(b, AstraLand.FORGE.x, AstraLand.FORGE.y)
		var gap := (to - at).normalized()
		_inlay(b, s, [at + gap * 3.0, to - gap * 5.6], 0.55, ember, 0.07)
	for n in 14: # ingots and unfinished things
		var u := _rng.randf_range(-20, 28)
		var v := _rng.randf_range(-28, 28)
		if Vector2(u, v).length() > 30.0 or AstraLand.in_the_way(_r, u, v, 1.0) or _on_works(Vector2(u, v), 1.4):
			continue
		var at := _p(b, u, v)
		if n % 2:
			for k in 4:
				l.box(at + Vector3((k % 2) * 0.55 - 0.27, 0.16 + (k / 2) * 0.3, 0), Vector3(0.48, 0.28, 1.2), GOLD.darkened(0.08 * k), Vector3(0, 40 * (n % 3), 0))
			_solid(b, at, 0.6, 0.7)
		else:
			pillar(l, at, 1.1, 0.5, BASALT.lightened(0.1), 1)
			MagitechLook.gem(glass, at + Vector3.UP * 1.9, Vector3.UP, 1.1, 0.24, ember)
			_solid(b, at, 0.6, 1.2)
	b.add(l)
	b.shine(s)
	_crystal(b, glass)
	w.pois.append(_p(b, -14, 0))
	_lamps(b, [Vector2(-18, 6), Vector2(-18, -6), Vector2(10, 23), Vector2(10, -23)], ember, 2.8)


static func _on_works(at: Vector2, room: float) -> bool:
	for h in AstraLand.HAMMERS:
		if at.distance_to(Vector2(h.x, h.y)) < h.z + 2.6 + room:
			return true
	for belt: Array in AstraLand.BELTS:
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, belt[0], belt[1])) < AstraLand.BELT_HALF + room:
			return true
	return false


# --- The Orrery ---------------------------------------------------------------------------------------

func _orrery(b: MapBuilder) -> void:
	_begin(AstraLand.ORRERY)
	var w: World = b.w
	var l := LowPoly.built()
	var s := LowPoly.built()
	var mid := _p(b, 0, 0)
	var tones := [[0.0, 5.0, NIGHT, DUSK], [5.0, 11.5, IVORY.darkened(0.26), PORCELAIN.darkened(0.32)], [11.5, 13.0, NIGHT, NIGHT.lightened(0.06)],
		[13.0, 20.5, PORCELAIN.darkened(0.26), IVORY.darkened(0.33)], [20.5, 22.0, NIGHT, DUSK], [22.0, 33.0, IVORY.darkened(0.3), PORCELAIN.darkened(0.36)]]
	for t: Array in tones:
		_paving(b, l, mid, t[0], t[1], t[2], t[3], 24 if t[1] < 6.0 else 48)
	for r: float in [5.0, 11.5, 13.0, 20.5, 22.0, 33.2]:
		_inlay_ring(b, s, mid, r, 0.15, GLOW)
	_signs(b, s, mid, 8.2, 20, GLOW, 1.4)
	_signs(b, s, mid, 16.8, 32, GLOW, 1.6)
	_signs(b, s, mid, 27.5, 44, GLOW, 1.8)
	for k in 12:
		var a := TAU * k / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		_inlay(b, s, [mid + out * 5.0, mid + out * 33.0], 0.09, GLOW.darkened(0.2))
	# Twelve ribs a hundred feet high, leaning out and in again to hold the heavens up (its ways in lie
	# between them).
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0 + PI / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		var foot := _ground(b, mid + out * 38.5)
		rib(l, bend(foot, foot + out * 7.0 + Vector3.UP * 20.0, mid + out * 24.0 + Vector3.UP * 38.0, 11), 1.05, 0.4, PORCELAIN, GOLD, 6)
		rib(l, bend(foot + Vector3.UP * 0.2 - out * 1.2, foot - out * 3.4 + Vector3.UP * 6.0, foot + out * 2.4 + Vector3.UP * 12.0, 6), 0.34, 0.1, GOLD, Color(0, 0, 0, 0))
		l.prism(foot - Vector3.UP * 0.6, foot + Vector3.UP * 0.9, 1.9, 1.45, 8, SHADE)
		l.prism(foot + Vector3.UP * 0.9, foot + Vector3.UP * 1.15, 1.55, 1.55, 8, GOLD)
		_solid(b, foot, 1.3, 9.0)
		var brow := mid + out * 24.0 + Vector3.UP * 38.0
		w.add_glow(brow, GLOW, 4.0)
		if k % 2 == 0:
			w.add_lamp(foot - out * 4.0 + Vector3.UP * 4.0, GLOW, 2.0, 20.0, 1.1)
	var crown := []
	for k in 25:
		var a := TAU * k / 24.0
		crown.append(mid + Vector3(cos(a) * 24.0, 38.0, sin(a) * 24.0))
	for k in 24:
		l.prism(crown[k], crown[k + 1], 0.42, 0.42, 5, GOLD)
	b.add(l)
	b.shine(s)
	w.astra_sights.add_heavens(mid + Vector3.UP * 24.0)
	w.add_lamp(mid + Vector3.UP * 7.0, GLOW, 2.6, 30.0, 1.0)
	w.pois.append(mid)
