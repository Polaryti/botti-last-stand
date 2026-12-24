@tool
class_name MapFeast
extends MapPiece
## Authored pieces of Thalys, the island of the god of feasts.

const GOLD := Color("f5bd59")
const CREAM := Color("f1d59e")
const CLAY := Color("ae513e")
const TEAL := Color("267b73")
const PLUM := Color("873654")
const WOOD := Color("654336")
const STONE := Color("c4996a")
const MOSS := Color("73823c")
const FRUIT := [Color("ffb83b"), Color("d94c53"), Color("8b499d"), Color("9ba445"), Color("f0813e")]
const COURT := 4.0
const BOSS_FROM := Vector3(0, COURT, -12)
const OUTLINE := [Vector3(-39, 0, -27), Vector3(39, 0, -27), Vector3(0, 0, 41)]
const GATE_NAMES := ["Orchard", "Vine", "Hearth"]
const POSTERNS := [-10.5, 10.5, -10.5]
const GATE_TILES := [Color("ad425d"), Color("3b8f82"), Color("c57838")]
# Bottom, top, exposed edge and inside edge of each stone course, in face space.
const COURSES := [Vector4(-1.4, 1.8, 1.10, -6.50), Vector4(1.8, 3.4, 0.10, -5.95),
	Vector4(3.4, 5.0, -0.90, -5.40), Vector4(5.0, 6.5, -1.90, -4.85),
	Vector4(6.5, 7.95, -2.75, -4.70), Vector4(7.95, 9.05, -3.30, -4.48)]

@export_enum("island", "court", "cornucopia", "orchard", "market", "kilns", "vineyard", "harbour", "ship", "shrine", "beacon", "grain", "bloom", "basin", "apiary") var kind := "court"
@export var cloth := TEAL


func land(t: Terrain, _at: Transform3D) -> void:
	if kind == "island":
		t.set_isle(PackedFloat32Array([90, 92, 82, 70, 73, 77, 89, 92, 93, 88, 85, 90, 99, 97, 91, 87]), 0.073)
		t.level(Vector2(0, 2), Vector2(39, 35), 0.0, COURT, 12.0)


func shapes_land() -> bool:
	return kind == "island"


func build(b: MapBuilder) -> void:
	match kind:
		"court": _court(b)
		"cornucopia": _cornucopia(b)
		"orchard": _orchard(b)
		"market": _market(b)
		"kilns": _kilns(b)
		"vineyard": _vineyard(b)
		"harbour": _harbour(b)
		"ship": FontaBuilder.sailboat(b, 26.0, true)
		"shrine": _shrine(b)
		"beacon": _lamp(b, Vector3.ZERO, cloth)
		"grain": _grain(b)
		"bloom": _bloom(b)
		"basin": _basin(b)
		"apiary": _apiary(b)


func _court(b: MapBuilder) -> void:
	if not b.is_preview:
		b.w.start_fort()
		var outline := PackedVector2Array()
		for corner: Vector3 in OUTLINE:
			outline.append(Vector2(corner.x, corner.z))
		b.w.fort.set_region(outline, COURT)
	var l := b.mesh()
	l.reads = {Grain.PLASTER: Grain.STONE} # (each stone of its faces is a box of its own)
	var light := b.mesh()
	_pave_court(b, l)
	for side in 3:
		var a: Vector3 = OUTLINE[side]
		var end: Vector3 = OUTLINE[(side + 1) % 3]
		var span := a.distance_to(end) * 0.5
		var along := (end - a).normalized()
		var out := along.cross(Vector3.UP) * -1.0
		var anchor := a.lerp(end, 0.5)
		var face := Transform3D(Basis(along, Vector3.UP, -out), anchor)
		# Face-space +Z points into the court; each higher course retreats from the base edge.
		var door: float = POSTERNS[side]
		var cuts: Array[Vector3] = [Vector3(door - 1.04, door + 1.04, 2.65), Vector3(-Fort.GATE_W * 0.5, Fort.GATE_W * 0.5, Fort.GATE_H)]
		cuts.sort_custom(func(left: Vector3, right: Vector3) -> bool: return left.x < right.x)
		var cursor := -span + 3.0
		for gap in cuts:
			_courses(b, l, face, cursor, gap.x, -1.4)
			_courses(b, l, face, gap.x, gap.y, gap.z)
			cursor = gap.y
		_courses(b, l, face, cursor, span - 3.0, -1.4)
		var postern := face * Vector3(door, 0, 0)
		if not b.is_preview:
			b.w.fort.add_door(b.xf * postern, out)
			b.w.add_enemy_block_xf(b.xf * face.translated_local(Vector3(door, 1.325, 0.22)), Vector3(2.08, 2.65, 2.2))
		_gate(b, l, GATE_NAMES[side], anchor, out, along)
		for offset: float in [-span * 0.52, 27.1]:
			_wall_banner(l, face * Vector3(offset, 0, 6.57), along, out, PLUM if offset < 0 else TEAL)
		for offset: float in [-span * 0.52, span * 0.52]:
			_braziers_on_face(l, light, face, offset)
		# A stair ramp leads onto an inside firing gallery above each doorway.
		var ledge := face * Vector3(0, 4.75, 7.0)
		var deck_xf := Transform3D(face.basis, ledge - Vector3.UP * 0.28)
		var walk_saved := l.base
		l.base = b.xf * deck_xf
		l.box(Vector3.ZERO, Vector3(24.0, 0.56, 4.4), STONE.darkened(0.17))
		l.box(Vector3(0, 0.23, 2.12), Vector3(24.0, 0.16, 0.21), GATE_TILES[side])
		# Stone brackets connect the gallery's underside to the sloped face, leaving both passages clear.
		for offset: float in [-11.15, -5.9, 5.9, 11.15]:
			l.prism(Vector3(offset, -2.15, -0.68), Vector3(offset, -0.22, 1.22), 0.29, 0.32, 6, STONE.darkened(0.31))
			l.box(Vector3(offset, -0.34, 1.12), Vector3(0.9, 0.32, 0.55), CREAM.darkened(0.28))
		l.base = walk_saved
		b.w.add_collider_xf(b.xf * deck_xf, Vector3(24.0, 0.56, 4.4))
		_court_stair(b, l, face, GATE_TILES[side])
	for vertex: Vector3 in OUTLINE:
		_pyramid_corner(b, l, light, vertex)
	b.add(l)
	b.shine(light)
	b._plant_clearings.append(Vector3(0, 0, 27))


## A stone stair against each wall, outside the processional routes and the shrine.
func _court_stair(b: MapBuilder, l: LowPoly, face: Transform3D, trim: Color) -> void:
	const TOP := 11.9
	const FOOT := 23.8
	const FROM_WALL := 7.7
	const HALF_WIDTH := 1.23
	const HEIGHT := 4.75
	const TREADS := 30
	var footing := _ground_local(b, face * Vector3(FOOT, 0, FROM_WALL)).y
	var base := minf(footing - 0.32, _ground_span(b, face * Vector3((FOOT + TOP) * 0.5, 0, FROM_WALL), Vector2(6.6, 6.6)).x - 0.18)
	var saved := l.base
	l.base *= face
	var depth := (FOOT - TOP) / TREADS
	for i in TREADS:
		var ratio := (i + 1.0) / TREADS
		var x := FOOT - depth * (i + 0.5)
		var y := lerpf(footing, HEIGHT, ratio)
		l.box(Vector3(x, (base + y) * 0.5 - 0.025, FROM_WALL), Vector3(depth + 0.008, y - base - 0.05, HALF_WIDTH * 2.0), STONE.darkened(0.09 + (i % 3) * 0.035), Vector3.ZERO, Grain.BLOCKS)
		l.box(Vector3(x, y - 0.055, FROM_WALL), Vector3(depth + 0.035, 0.11, HALF_WIDTH * 2.0 + 0.09), CREAM.darkened(0.16))
		for edge: float in [-1.0, 1.0]:
			l.box(Vector3(x, y + 0.012, FROM_WALL + edge * 1.02), Vector3(depth + 0.025, 0.024, 0.18), trim)
	l.base = saved
	if not b.is_preview:
		var points := PackedVector3Array()
		for z: float in [FROM_WALL - HALF_WIDTH, FROM_WALL + HALF_WIDTH]:
			points.append_array(PackedVector3Array([Vector3(TOP, base, z), Vector3(TOP, HEIGHT, z),
				Vector3(FOOT, base, z), Vector3(FOOT, footing, z)]))
		b.w.add_wedge(b.xf * face, points)
		b.w.grid_block_turned(b.xf * face.translated_local(Vector3((TOP + FOOT) * 0.5, 0, FROM_WALL)),
			Vector3(FOOT - TOP, 1, HALF_WIDTH * 2.0))


func _courses(b: MapBuilder, l: LowPoly, face: Transform3D, start: float, end: float, opening: float) -> void:
	var saved := l.base
	l.base *= face
	var span := end - start
	var midpoint := (start + end) * 0.5
	for i in COURSES.size():
		var course: Vector4 = COURSES[i]
		var low := maxf(course.x, opening)
		if course.y <= low:
			continue
		var height := course.y - low
		var thickness := course.z - course.w
		var at := Vector3(midpoint, low + height * 0.5, -(course.z + course.w) * 0.5)
		var size := Vector3(span + 0.03, height, thickness)
		var shade := STONE.lerp(CREAM, 0.13 * i).darkened(0.05 * (i % 2))
		l.box(at, size, shade)
		l.box(Vector3(midpoint, course.y - 0.09, -course.z - 0.035), Vector3(span + 0.07, 0.16, 0.10), TEAL if i in [1, 4] else CREAM)
		if opening < 0.0 and i == 0:
			b.w.add_solid_xf(b.xf * face.translated_local(at), size)
		else:
			b.w.add_collider_xf(b.xf * face.translated_local(at), size)
		var stagger := 0.46 * (i % 2)
		for j in floori((span - stagger) / 1.65):
			var x := start + stagger + (j + 0.5) * 1.65
			l.box(Vector3(x, course.y - height * 0.42, -course.z - 0.019), Vector3(1.61, height * 0.69, 0.07), shade.darkened(0.045 * ((j * 7 + i) % 5)))
	l.base = saved


func _braziers_on_face(l: LowPoly, light: LowPoly, face: Transform3D, offset: float) -> void:
	var at := face * Vector3(offset, 9.05, 3.92)
	l.prism(at, at + Vector3.UP * 1.1, 0.44, 0.27, 8, CLAY)
	l.prism(at + Vector3.UP * 1.1, at + Vector3.UP * 1.38, 0.33, 0.58, 8, GOLD)
	light.ovoid(at + Vector3.UP * 1.56, Vector3(0.34, 0.50, 0.34), GOLD, CLAY, 3, 7)


func _pyramid_corner(b: MapBuilder, l: LowPoly, light: LowPoly, vertex: Vector3) -> void:
	# Solid corner piers stitch the diagonal faces together. Terraces taper above each corner.
	var centre := vertex.move_toward(Vector3.ZERO, 1.65)
	for i in 7:
		var h := 1.68
		var radius := 6.5 - i * 0.77
		var at := centre.move_toward(Vector3.ZERO, i * 0.33) + Vector3.UP * (i * h - 0.55)
		l.prism(at, at + Vector3.UP * (h - 0.05), radius, radius - 0.18, 6, STONE.lerp(CREAM, i * 0.095)) # (its top under the band's, not in its plane)
		l.prism(at + Vector3.UP * (h - 0.17), at + Vector3.UP * h, radius, radius, 6, TEAL if i in [2, 5] else GOLD.darkened(0.18))
		if i == 0:
			var bottom := minf(at.y - 0.2, _ground_span(b, at, Vector2(radius, radius)).x - 0.2)
			l.prism(Vector3(at.x, bottom, at.z), at + Vector3.UP * 0.02, radius * 1.015, radius, 6, STONE.darkened(0.18))
			var top := at.y + h
			b.solid(Vector3(at.x, (top + bottom) * 0.5, at.z), Vector3(8.8, top - bottom, 8.8))
		else:
			b.collider(at + Vector3.UP * h * 0.5, Vector3.ONE * (radius * 1.14) * Vector3(1.0, h / (radius * 1.14), 1.0))
	var flame := centre.move_toward(Vector3.ZERO, 2.05) + Vector3.UP * 11.8
	l.prism(flame - Vector3.UP * 0.65, flame + Vector3.UP * 0.12, 0.82, 1.45, 6, GOLD)
	light.ovoid(flame + Vector3.UP * 0.52, Vector3(0.71, 1.25, 0.71), GOLD, CLAY, 4, 9)
	b.w.add_glow(b.xf * (flame + Vector3.UP), GOLD, 10.0)


func _pave_court(b: MapBuilder, l: LowPoly) -> void:
	# Each gate has a coloured avenue that meets the bronze ring at the Cornucopia.
	var approaches := [Vector2(0, -28), Vector2(22, 8), Vector2(-22, 8), Vector2(0, 19)]
	for x in range(-24, 25):
		for z in range(-25, 22):
			var point := Vector2(x, z)
			var r := point.length()
			var gap := INF
			var road := 0
			for i in approaches.size():
				var d := point.distance_to(Geometry2D.get_closest_point_to_segment(point, Vector2.ZERO, approaches[i]))
				if d < gap:
					gap = d
					road = i
			if gap > 2.45 and r > 9.5:
				continue
			var at := Vector3(x, 0.042, z)
			var paint: Color = GATE_TILES[road] if road < GATE_TILES.size() else TEAL
			var col := STONE.lightened(0.06) if (x + z) % 2 == 0 else CREAM.darkened(0.21)
			if r > 8.25 and r < 9.6:
				col = GOLD.darkened(0.23) if (x + z) % 2 == 0 else PLUM
			elif r > 9.6 and (gap > 1.70 or (gap < 0.55 and (x + z) % 4 == 0)):
				col = paint
			elif r < 8.25 and (x - z) % 5 == 0:
				col = paint.darkened(0.12)
			l.box(at, Vector3(0.983, 0.055, 0.983), col)
	for side: int in [-1, 1]:
		var table := Vector3(side * 8.5, 0, -4.7)
		l.box(table + Vector3.UP * 0.9, Vector3(5.3, 0.16, 1.87), WOOD)
		l.box(table + Vector3.UP * 1.0, Vector3(3.9, 0.05, 2.0), PLUM if side < 0 else TEAL)
		for j: float in [-2.25, 2.25]:
			l.box(table + Vector3(j, 0.45, 0.0), Vector3(0.25, 0.9, 1.6), WOOD)
		for i in 12:
			var size := 0.19 + (i % 3) * 0.052
			var at := table + Vector3(-2.2 + (i % 6) * 0.82, 1.02 + _fruit_base(size, i), -0.46 + floorf(i / 6.0) * 0.92)
			_fruit(l, at, size, i)
		b.solid(table + Vector3.UP * 0.47, Vector3(5.2, 0.95, 1.75))


func _wall_banner(l: LowPoly, at: Vector3, along: Vector3, out: Vector3, col: Color) -> void:
	var a := at + Vector3.UP * 5.37
	l.prism(a - along * 1.6, a + along * 1.6, 0.065, 0.065, 7, GOLD)
	for side: float in [-1.0, 1.0]:
		var peg := a + along * side * 1.48
		l.prism(peg, peg + out * 1.85, 0.072, 0.058, 6, WOOD.darkened(0.18))
		l.ovoid(peg, Vector3.ONE * 0.12, GOLD, CLAY, 3, 6)
	var top := a - Vector3.UP * 0.08
	var base := at + Vector3.UP * 2.82 - out * 0.09
	for i in 10:
		var x := (i / 10.0 - 0.5) * 2.82
		var next := ((i + 1) / 10.0 - 0.5) * 2.82
		var p := top + along * x
		var q := top + along * next
		var r := base + along * x - Vector3.UP * (0.32 - absf(x) * 0.15)
		var t := base + along * next - Vector3.UP * (0.32 - absf(next) * 0.15)
		var dye := GOLD if i in [0, 9] else col.lightened(0.045 * (i % 3))
		l._tri(p, q, t, at + out, dye)
		l._tri(p, t, r, at + out, dye)
	var emblem := at + Vector3.UP * 4.07 - out * 0.068
	for i in 8:
		var angle := TAU * i / 8.0
		var next := TAU * (i + 1) / 8.0
		var left := emblem + (along * cos(angle) + Vector3.UP * sin(angle)) * 0.50
		var right := emblem + (along * cos(next) + Vector3.UP * sin(next)) * 0.50
		l.prism(left, right, 0.038, 0.038, 5, GOLD)
	l.prism(emblem - along * 0.34 - Vector3.UP * 0.12, emblem + along * 0.34 - Vector3.UP * 0.12, 0.058, 0.058, 5, CREAM)
	l.prism(emblem - Vector3.UP * 0.20, emblem + Vector3.UP * 0.30, 0.092, 0.013, 6, GOLD)


func _gate(b: MapBuilder, l: LowPoly, gate_name: String, at: Vector3, out: Vector3, along: Vector3) -> void:
	for end: float in [-1.0, 1.0]:
		var post := at + along * end * (Fort.GATE_W * 0.5 + 0.42) + out * 1.17
		l.prism(post, post + Vector3.UP * 5.1, 0.43, 0.38, 6, CLAY)
		l.prism(post + Vector3.UP * 4.2, post + Vector3.UP * 4.48, 0.58, 0.58, 6, GOLD)
	var gate := Node3D.new()
	gate.position = b.xf * at
	gate.basis = Basis(along, Vector3.UP, -out)
	b.w.add_child(gate)
	var rows: Array[Node3D] = []
	for row in 5:
		var boards := LowPoly.built()
		var y := (row + 0.5) * Fort.GATE_H / 5.0
		for i in 8:
			var x := (i - 3.5) * Fort.GATE_W / 8.0
			boards.box(Vector3(x, y, 0), Vector3(0.67, Fort.GATE_H / 5.0, 0.48), WOOD.lightened(0.05 * (i % 3)))
			boards.box(Vector3(x, y, 0), Vector3(0.10, 0.12, 0.55), GOLD)
		for z in [-0.27, 0.27]:
			boards.box(Vector3(0, y - 0.22, z), Vector3(Fort.GATE_W, 0.12, 0.07), TEAL)
		var mesh := MeshInstance3D.new()
		mesh.mesh = boards.commit()
		StaticBatch.wear(mesh)
		gate.add_child(mesh)
		rows.append(mesh)
	if not b.is_preview:
		b.w.fort.add_gate_at(gate_name, b.xf * at, out, gate, rows)


func _walkway(b: MapBuilder, l: LowPoly, foot: Vector3, top: Vector3, wide: float, colour: Color) -> void:
	var along := (top - foot).normalized()
	var across := Vector3.UP.cross(along).normalized()
	var normal := along.cross(across)
	var xf := Transform3D(Basis(across, normal, along), foot.lerp(top, 0.5) - normal * 0.13)
	var size := Vector3(wide, 0.26, foot.distance_to(top) + 0.08)
	var saved := l.base
	l.base = saved * xf
	l.box(Vector3.ZERO, size, colour)
	for i in ceili(size.z / 0.65):
		var z := -size.z * 0.5 + i * 0.65
		l.box(Vector3(0, 0.138, z), Vector3(wide, 0.018, 0.065), colour.lightened(0.22))
	l.base = saved
	b.w.add_collider_xf(b.xf * xf, size)


## A hollow woven horn eight metres high, with a bronze lip and a spill of oversized harvest.
func _cornucopia(b: MapBuilder) -> void:
	var l := b.mesh()
	var light := b.mesh()
	l.prism(Vector3.ZERO, Vector3.UP * 0.7, 3.05, 2.8, 12, CLAY)
	l.prism(Vector3.UP * 0.7, Vector3.UP * 0.9, 2.83, 2.83, 12, CREAM)
	l.prism(Vector3.UP * 0.9, Vector3.UP * 0.98, 2.7, 2.7, 12, TEAL)
	b.solid(Vector3.UP * 0.48, Vector3(5.0, 0.96, 5.0))
	var rings: Array[PackedVector3Array] = []
	var centres := PackedVector3Array()
	const TEETH := 24
	const SECTIONS := 34
	for i in SECTIONS + 1:
		var t := float(i) / SECTIONS
		var p := Vector3(0, 3.38 + t * t * 7.5 - t * 2.7, 1.1 - sin(t * PI * 0.75) * 6.4)
		var tangent := Vector3(0, 15.0 * t - 2.7, -6.4 * PI * 0.75 * cos(t * PI * 0.75)).normalized()
		var top := Vector3.RIGHT.cross(tangent)
		var r := 2.65 * pow(1.0 - t, 1.45) + 0.12
		var ring := PackedVector3Array()
		for q in TEETH:
			var a := TAU * q / TEETH
			ring.append(p + (Vector3.RIGHT * cos(a) + top * sin(a)) * r)
		rings.append(ring)
		centres.append(p)
	for i in SECTIONS:
		for q in TEETH:
			var j := (q + 1) % TEETH
			var a := rings[i][q]
			var c := rings[i][j]
			var d := rings[i + 1][q]
			var e := rings[i + 1][j]
			var middle := (a + c + d + e) * 0.25
			var inner := centres[i].lerp(centres[i + 1], 0.5)
			var wicker := (GOLD if i % 4 == 2 else WOOD.lerp(GOLD, 0.54)).lightened(0.1 * ((i + q) % 2))
			l._tri(a, c, e, inner, wicker)
			l._tri(a, e, d, inner, wicker)
			l._tri(a, e, c, middle + (middle - inner), wicker.darkened(0.32))
			l._tri(a, d, e, middle + (middle - inner), wicker.darkened(0.32))
			if i in [0, 2, 8, 16, 25, 33]:
				l.prism(a, c, 0.09, 0.09, 5, GOLD if i in [0, 2] else CLAY)
			if q % 3 == 0:
				l.prism(a, d, 0.05, 0.05, 4, CREAM)
	if not b.is_preview:
		var sections := [0, 3, 7, 12, 18, 24, 29, SECTIONS]
		for k in sections.size() - 1:
			var hull := PackedVector3Array()
			for index: int in sections.slice(k, k + 2):
				for q in range(0, TEETH, 2):
					hull.append(rings[index][q])
			b.w.add_wedge(b.xf, hull)
		# Support the spill without making a square invisible obstacle around the horn.
		b.w.add_wedge(b.xf, PackedVector3Array([
			Vector3(-1.75, 0, 0.9), Vector3(1.75, 0, 0.9), Vector3(-1.7, 0, 4.85), Vector3(1.7, 0, 4.85),
			Vector3(-1.55, _spill_height(0.9) + 0.14, 0.9), Vector3(1.55, _spill_height(0.9) + 0.14, 0.9), Vector3(-1.1, _spill_height(4.85) + 0.18, 4.85), Vector3(1.1, _spill_height(4.85) + 0.18, 4.85)]))
		b.no_walk(Vector3(0, 0, 1.5), Vector3(3.8, 1.0, 6.4))
		b.no_walk(Vector3(0, 0, -2.35), Vector3(3.2, 1.0, 2.6))
	# The spill rests on one continuous pile. Its shoulders taper to the paving at the outer edge.
	var rng := b.seeded()
	for row in 7:
		for column in 6:
			var z := 1.12 + row * 0.60 + rng.randf_range(-0.11, 0.11)
			var x := (column - 2.5) * (0.48 + row * 0.025) + rng.randf_range(-0.07, 0.07)
			var size := rng.randf_range(0.24, 0.47) * lerpf(1.16, 0.79, row / 6.0)
			var pick := row * 6 + column
			var mound := _spill_height(z)
			# The large fruit overlap enough to read as a continuous load from mouth to paving.
			_fruit(l, Vector3(x, mound + _fruit_base(size, pick) - 0.09, z), size, pick)
	var bedding := LowPoly.new()
	bedding.base = l.base
	for row in 8:
		var z := 0.90 + row * 0.57
		var next := z + 0.57
		var span := lerpf(1.31, 1.55, row / 7.0)
		var a := Vector3(-span, _spill_height(z), z)
		var c := Vector3(span, _spill_height(z), z)
		var d := Vector3(-span, _spill_height(next), next)
		var e := Vector3(span, _spill_height(next), next)
		bedding._tri(a, c, e, a - Vector3.UP, CLAY.darkened(0.18))
		bedding._tri(a, e, d, a - Vector3.UP, WOOD.lerp(CLAY, 0.55))
		bedding._tri(a, d, Vector3(-span, 0.08, next), Vector3(0, 0, z), CLAY.darkened(0.25))
		bedding._tri(a, Vector3(-span, 0.08, next), Vector3(-span, 0.08, z), Vector3(0, 0, z), WOOD)
		bedding._tri(c, e, Vector3(span, 0.08, next), Vector3(0, 0, z), CLAY.darkened(0.25))
		bedding._tri(c, Vector3(span, 0.08, next), Vector3(span, 0.08, z), Vector3(0, 0, z), WOOD)
	for i in 7:
		var at := Vector3(-1.23 + i * 0.41, _spill_height(1.31) - 0.04, 1.31)
		_wheat(l, at, 1.20, 3)
	for i in 22:
		var a := TAU * i / 22.0
		var p := Vector3(cos(a), 0.95, sin(a)) * Vector3(2.60, 1, 2.60)
		light.ovoid(p, Vector3(0.11, 0.06, 0.11), GOLD, CLAY, 2, 5)
	var horn := b.add(l)
	b.add(bedding).reparent(horn)
	var shine := b.add(light)
	shine.material_override = MesenllaBuilder.glow_material()
	shine.reparent(horn)
	b.w.add_glow(b.xf * Vector3(0, 3.9, 1.6), GOLD, 8.7)
	b.w.add_glow(b.xf * Vector3(0, 5.0, -2.5), Color("fa9352"), 6.6)
	if not b.is_preview:
		b.w.fort.set_heart(b.xf.origin, horn, "Cornucopia", 5.9)


static func _spill_height(z: float) -> float:
	return maxf(0.08, 2.21 - (z - 0.9) * 0.53)


static func _fruit_base(size: float, kind_id: int) -> float:
	if kind_id % 5 == 2:
		return size
	return size * (0.72 if kind_id % 3 == 0 else 1.03)


static func _fruit(l: LowPoly, at: Vector3, size: float, kind_id: int) -> void:
	var col: Color = FRUIT[kind_id % FRUIT.size()]
	if kind_id % 5 == 2:
		for i in 5:
			var a := TAU * i / 5.0
			l.ovoid(at + Vector3(cos(a), sin(a), cos(a * 2.0)) * size * 0.46, Vector3.ONE * size * 0.56, col, col.darkened(0.48), 3, 6)
	else:
		var aspect := Vector3(1, 0.72 if kind_id % 3 == 0 else 1.03, 0.94)
		l.ovoid(at, aspect * size, col, col.darkened(0.38), 4, 8)
	l.prism(at + Vector3.UP * size * 0.68, at + Vector3(size * 0.4, size * 1.23, 0), size * 0.07, size * 0.025, 4, MOSS.darkened(0.24))
	l.ovoid(at + Vector3(size * 0.36, size, 0.02), Vector3(0.46, 0.14, 0.28) * size, MOSS.lightened(0.12), TEAL, 2, 5)


static func _wheat(l: LowPoly, at: Vector3, tall: float, stalks: int) -> void:
	for i in stalks:
		var a := TAU * i / stalks
		var head := at + Vector3(cos(a) * tall * 0.31, tall * (0.84 + 0.09 * (i % 3)), sin(a) * tall * 0.31)
		l.prism(at, head, tall * 0.027, tall * 0.017, 4, MOSS)
		for k in 3:
			var side := -1.0 if k % 2 else 1.0
			var seed := head + Vector3(side * 0.065, k * 0.09, 0) * tall
			l.ovoid(seed, Vector3(0.062, 0.115, 0.048) * tall, GOLD, CLAY, 2, 4, Basis(Vector3.BACK, -side * 0.44))


func _orchard(b: MapBuilder) -> void:
	FontaFlora.tree(b, "pomegranate", b.seeded().randf_range(3.3, 4.8))
	var l := b.cell()
	for i in 11:
		var a := i * 2.39
		var at := b.on_ground(Vector3(cos(a) * (1.35 + i * 0.15), 0, sin(a) * (1.35 + i * 0.15)))
		_fruit(l, b.xf.affine_inverse() * at + Vector3.UP * (_fruit_base(0.21, i) - 0.025), 0.21, i)
	FontaFlora.wildflowers(b, 6.8)


func _grain(b: MapBuilder) -> void:
	var l := FontaFlora.herb_cell(b)
	l.base = b.xf
	var rng := b.seeded()
	var to_local := b.xf.affine_inverse()
	for i in (84 if b.quality > 0 else 40):
		var x := rng.randf_range(-6.1, 6.1)
		var row := i % 7 - 3
		var z := row * 0.77 + rng.randf_range(-0.2, 0.2)
		l.plant_root = b.on_ground(Vector3(x, 0, z))
		_wheat(l, to_local * l.plant_root, rng.randf_range(0.63, 1.2), 2)


func _ground_local(b: MapBuilder, at: Vector3) -> Vector3:
	return b.xf.affine_inverse() * b.on_ground(at)


## The lowest and highest corners plus centre of a rectangular prop's footing.
func _ground_span(b: MapBuilder, at: Vector3, half: Vector2) -> Vector2:
	var centre := _ground_local(b, Vector3(at.x, 0.0, at.z)).y
	var height := Vector2(centre, centre)
	for x: float in [-half.x, half.x]:
		for z: float in [-half.y, half.y]:
			var y := _ground_local(b, Vector3(at.x + x, 0, at.z + z)).y
			height.x = minf(height.x, y)
			height.y = maxf(height.y, y)
	return height


func _foundation(b: MapBuilder, l: LowPoly, at: Vector3, half: Vector2) -> Vector3:
	var ground := _ground_span(b, at, half)
	var low := ground.x - 0.19
	var top := ground.y + 0.11
	var middle := Vector3(at.x, (low + top) * 0.5, at.z)
	var size := Vector3(half.x * 2.0, top - low, half.y * 2.0)
	l.box(middle, size, STONE.darkened(0.14))
	l.box(Vector3(at.x, top - 0.045, at.z), Vector3(size.x + 0.045, 0.09, size.z + 0.045), CREAM.darkened(0.25))
	b.collider(middle, size)
	return Vector3(at.x, top, at.z)


func _tile_on_ground(b: MapBuilder, l: LowPoly, at: Vector3, size: Vector2, colour: Color, trim: Color) -> void:
	for half: Vector2 in [size * 0.5, size * 0.33]:
		var points: Array[Vector3] = []
		for corner: Vector2 in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]:
			var ground := _ground_local(b, at + Vector3(corner.x, 0.0, corner.y))
			points.append(ground + Vector3.UP * (0.043 if half.x < size.x * 0.5 else 0.025))
		var dye := trim if half.x < size.x * 0.5 else colour
		l._tri(points[0], points[1], points[2], points[0] + Vector3.DOWN, dye)
		l._tri(points[0], points[2], points[3], points[0] + Vector3.DOWN, dye)


func _stall(b: MapBuilder, l: LowPoly, p: Vector3, colours: Array) -> void:
	for dx in [-2.4, 2.4]:
		for dz in [-1.65, 1.65]:
			l.prism(p + Vector3(dx, 0, dz), p + Vector3(dx, 3.35 - dz * 0.18, dz), 0.13, 0.105, 5, WOOD)
	for i in 10:
		var x := (i - 4.5) * 0.50
		l.box(p + Vector3(x, 3.24, 0), Vector3(0.515, 0.10, 3.65), colours[i % colours.size()], Vector3(10, 0, 0))
		l.box(p + Vector3(x, 2.80 - 0.06 * (i % 2), 1.79), Vector3(0.51, 0.36, 0.08), colours[i % colours.size()])
	l.box(p + Vector3(0, 0.86, 0.42), Vector3(4.35, 0.18, 1.6), WOOD)
	for x: float in [-1.80, 1.80]:
		for z: float in [-0.15, 1.02]:
			l.box(p + Vector3(x, 0.41, z), Vector3(0.19, 0.82, 0.19), WOOD.darkened(0.18))
	b.solid(p + Vector3(0, 0.49, 0.42), Vector3(4.1, 0.98, 1.45))
	for i in 14:
		var size := 0.21 + (i % 3) * 0.04
		_fruit(l, p + Vector3((i % 7 - 3) * 0.56, 0.95 + _fruit_base(size, i) - 0.025, floorf(i / 7.0) * 0.56), size, i)


func _market(b: MapBuilder) -> void:
	var l := b.mesh()
	var dais := _foundation(b, l, Vector3.ZERO, Vector2(2.68, 1.94))
	_stall(b, l, dais, [cloth, CREAM, cloth])
	for i in 4:
		var at := Vector3(-2.8 + i * 1.9, 0, 2.58)
		_tile_on_ground(b, l, at, Vector2(1.20, 0.9), cloth.darkened(0.25), GOLD.darkened(0.25))
	b.add(l)
	_lamp(b, _ground_local(b, Vector3(3.45, 0, 1.82)), GOLD)


func _kilns(b: MapBuilder) -> void:
	var l := b.mesh()
	for i in 3:
		var x := (i - 1) * 4.4
		var at := _foundation(b, l, Vector3(x, 0, 0), Vector2(1.82, 1.72))
		l.prism(at, at + Vector3.UP * 1.3, 1.65, 1.65, 12, STONE)
		l.ovoid(at + Vector3.UP * 1.25, Vector3(1.63, 1.49, 1.52), CLAY, WOOD, 5, 12)
		l.prism(at + Vector3(0.7, 1.6, -0.6), at + Vector3(0.7, 3.3, -0.6), 0.42, 0.34, 8, CREAM)
		l.box(at + Vector3(0, 1.06, 1.44), Vector3(1.0, 0.67, 0.12), WOOD.darkened(0.6))
		var heat := b.mesh()
		heat.box(at + Vector3(0, 0.91, 1.52), Vector3(0.8, 0.21, 0.06), GOLD)
		b.shine(heat)
		b.w.add_glow(b.xf * (at + Vector3(0, 1.05, 1.75)), Color("ff9a4c"), 4.5)
		b.solid(at + Vector3.UP * 0.9, Vector3(2.45, 1.8, 2.45))
	b.add(l)


func _vineyard(b: MapBuilder) -> void:
	var l := b.mesh()
	for row in 3:
		var z := row * 3.7
		for knot in 7:
			var at := b.xf.affine_inverse() * b.on_ground(Vector3((knot - 3) * 2.8, 0, z))
			l.prism(at - Vector3.UP * 0.12, at + Vector3.UP * 1.8, 0.08, 0.065, 5, WOOD)
			if knot < 6:
				var next := b.xf.affine_inverse() * b.on_ground(Vector3((knot - 2) * 2.8, 0, z))
				l.prism(at + Vector3.UP * 1.58, next + Vector3.UP * 1.58, 0.04, 0.04, 4, WOOD)
				for i in 3:
					var bunch := at.lerp(next, (i + 0.5) / 3.0) + Vector3.UP * 1.32
					l.ovoid(bunch + Vector3.UP * 0.29, Vector3(0.55, 0.32, 0.36), MOSS, TEAL.darkened(0.27), 3, 6)
					l.prism(bunch + Vector3.UP * 0.13, bunch + Vector3.UP * 0.38, 0.037, 0.025, 5, MOSS)
					_fruit(l, bunch, 0.23, 2)
	b.add(l)


## A roofed honey press with drying combs, and two live hives in the surrounding flowers.
func _apiary(b: MapBuilder) -> void:
	var l := b.mesh()
	var floor := _foundation(b, l, Vector3(0, 0, -1.7), Vector2(3.0, 1.48))
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.16, 1.16]:
			var post := floor + Vector3(side * 2.63, 0, z)
			l.box(post + Vector3.UP * 0.12, Vector3(0.43, 0.24, 0.43), STONE)
			l.box(post + Vector3.UP * 1.16, Vector3(0.22, 2.34, 0.22), WOOD)
		var hive := Vector3(side * 3.75, 0, 2.35)
		if not b.is_preview:
			b.w.hive_spots.append(b.on_ground(hive))
		_tile_on_ground(b, l, hive + Vector3(0, 0, 1.4), Vector2(1.38, 0.82), cloth, GOLD)
		_lamp(b, _ground_local(b, Vector3(side * 2.32, 0, 1.65)), GOLD, true, 4.2)
	for z: float in [-1.22, 1.22]:
		l.box(floor + Vector3(0, 2.29, z), Vector3(5.93, 0.22, 0.22), WOOD)
	for i in 12:
		l.box(floor + Vector3((i - 5.5) * 0.51, 2.53, 0), Vector3(0.53, 0.17, 3.42),
			cloth if i % 3 != 1 else CREAM, Vector3(-8, 0, 0))
	l.box(floor + Vector3(0, 0.76, 0.22), Vector3(4.55, 0.16, 1.12), WOOD)
	for side: float in [-1.0, 1.0]:
		l.box(floor + Vector3(side * 1.9, 0.37, 0.22), Vector3(0.21, 0.73, 1.08), WOOD.darkened(0.18))
	b.solid(floor + Vector3(0, 0.40, 0.22), Vector3(4.5, 0.8, 1.10))
	for i in 3:
		var jar := floor + Vector3(-1.6 + i * 0.68, 0.84, 0.32)
		l.prism(jar, jar + Vector3.UP * 0.53, 0.27, 0.35, 10, CLAY)
		l.prism(jar + Vector3.UP * 0.53, jar + Vector3.UP * 0.66, 0.35, 0.24, 10, CREAM)
		l.prism(jar + Vector3.UP * 0.64, jar + Vector3.UP * 0.72, 0.24, 0.24, 10, GOLD)
	for i in 3:
		var comb := floor + Vector3(0.73 + i * 0.52, 1.14, 0.27)
		l.box(comb, Vector3(0.46, 0.65, 0.095), WOOD)
		for row in 4:
			for col in 2:
				var cell := comb + Vector3((col - 0.5) * 0.16 + (row % 2 - 0.5) * 0.055, (row - 1.5) * 0.125, 0.048)
				l.prism(cell, cell + Vector3.BACK * 0.029, 0.072, 0.061, 6, GOLD.darkened(0.079 * ((row + col) % 3)))
	b.add(l)


func _harbour(b: MapBuilder) -> void:
	var l := b.mesh()
	var start := _ground_local(b, Vector3.ZERO)
	# A stone landing fills the gap below the ramp's first planks on the sloped beach.
	_foundation(b, l, Vector3(0, 0, -0.45), Vector2(2.38, 0.68))
	_walkway(b, l, start, Vector3(0, 0, 5), 4.6, WOOD)
	_walkway(b, l, Vector3(0, 0, 5), Vector3(0, 0, 27), 4.6, WOOD)
	_walkway(b, l, Vector3(-11, 0, 26), Vector3(11, 0, 26), 2.5, WOOD)
	for i in 5:
		for x in [-2.2, 2.2]:
			var at := Vector3(x, 0, 5.5 + i * 4.8)
			l.prism(at - Vector3.UP * 5.0, at + Vector3.UP * 1.05, 0.24, 0.24, 7, WOOD)
			l.prism(at + Vector3.UP * 0.86, at + Vector3.UP * 0.98, 0.28, 0.28, 7, CREAM)
	for x in [-8.5, 8.5]:
		var bollard := Vector3(x, 0, 26.6)
		l.prism(bollard - Vector3.UP * 4.9, bollard + Vector3.UP * 1.2, 0.34, 0.3, 8, WOOD)
		l.prism(bollard + Vector3.UP * 0.62, Vector3(x * 0.83, 0.95, 29.1), 0.055, 0.055, 5, CREAM)
	# The landing extends to a real boarding plank amidships.
	_walkway(b, l, Vector3(0, 0, 26.8), Vector3(0, 0.66, 31.4), 1.95, WOOD)
	b.add(l)
	for z in [6, 15, 24]:
		_lamp(b, Vector3(-2, 0, z), GOLD)


func _shrine(b: MapBuilder) -> void:
	var l := b.mesh()
	l.prism(Vector3.ZERO, Vector3.UP * 0.5, 4.9, 4.55, 12, STONE)
	l.prism(Vector3.UP * 0.5, Vector3.UP * 0.75, 4.56, 4.48, 12, CREAM)
	for i in 7:
		var a := (0.24 + i * 0.087) * TAU
		var at := Vector3(cos(a) * 4.05, 0.75, -sin(a) * 4.05)
		l.prism(at - Vector3.UP * 0.08, at + Vector3.UP * 0.2, 0.55, 0.55, 8, CLAY)
		l.prism(at, at + Vector3.UP * 4.1, 0.36, 0.31, 8, CREAM)
		l.prism(at + Vector3.UP * 4.1, at + Vector3.UP * 4.4, 0.56, 0.59, 8, GOLD)
		if i % 2 == 0:
			_lamp(b, at + Vector3.UP * 4.4, GOLD, false)
		b.solid(at + Vector3.UP * 2.0, Vector3(0.82, 4.0, 0.82))
	for i in 4:
		var x := (i - 1.5) * 0.82
		_wheat(l, Vector3(x, 0.77, -1.85), 1.6, 4)
		_fruit(l, Vector3(x, 0.75 + _fruit_base(0.37, i) - 0.015, -0.82), 0.37, i)
	b.collider(Vector3.UP * 0.34, Vector3(6, 0.70, 6))
	b.add(l)


func _lamp(b: MapBuilder, at: Vector3, colour: Color, tall := true, reach := 5.2) -> void:
	var l := b.cell()
	var base := at + Vector3.UP * (2.65 if tall else 0.24)
	if tall:
		l.prism(at - Vector3.UP * 0.12, base, 0.095, 0.068, 6, WOOD)
	else:
		l.prism(at - Vector3.UP * 0.035, base, 0.21, 0.135, 8, GOLD.darkened(0.25))
	l.prism(base, base + Vector3.UP * 0.15, 0.15, 0.35, 8, CLAY)
	l.prism(base + Vector3.UP * 0.15, base + Vector3.UP * 0.38, 0.35, 0.36, 8, WOOD)
	var light := b.mesh()
	light.ovoid(base + Vector3.UP * 0.4, Vector3(0.29, 0.32, 0.29), colour, colour.darkened(0.47), 3, 7)
	b.shine(light)
	b.w.add_glow(b.xf * (base + Vector3.UP * 0.42), colour, reach)


## Beds of tall flowers are laid out in drifts, with a different palette at each village.
func _bloom(b: MapBuilder) -> void:
	var l := FontaFlora.herb_cell(b)
	l.base = b.xf
	var rng := b.seeded()
	var colours := [cloth, cloth.lightened(0.27), CREAM, Color("a84d78"), Color("f2a545")]
	var to_local := b.xf.affine_inverse()
	for i in (46 if b.quality > 0 else 26):
		var row := i % 4
		var x := rng.randf_range(-5.55, 5.55)
		var z := (row - 1.5) * 0.85 + 0.45 * sin(x * 0.56) + rng.randf_range(-0.28, 0.28)
		l.plant_root = b.on_ground(Vector3(x, 0, z))
		var base := to_local * l.plant_root
		var tall := rng.randf_range(0.36, 1.23)
		var head := base + Vector3(rng.randf_range(-0.08, 0.08), tall, rng.randf_range(-0.09, 0.09))
		var dye: Color = colours[(row + rng.randi_range(0, 2)) % colours.size()]
		l.prism(base, head, 0.021, 0.011, 4, MOSS)
		for side: float in [-1.0, 1.0]:
			var leaf := base.lerp(head, 0.28 if side > 0.0 else 0.54)
			var mid := leaf + Vector3(side * 0.14, 0.085, 0)
			var tip := leaf + Vector3(side * 0.3, 0.12, 0)
			l.leaf(leaf, mid + Vector3.BACK * 0.065, tip, MOSS.lightened(0.16))
			l.leaf(leaf, tip, mid + Vector3.FORWARD * 0.065, MOSS)
		for j in 5:
			var a := TAU * j / 5.0 + x
			var out := Vector3(cos(a), 0, sin(a))
			var edge := out.cross(Vector3.UP) * 0.064
			var middle := head + out * 0.12 + Vector3.UP * 0.017
			var tip := head + out * 0.216 + Vector3.UP * 0.058
			l.leaf(head, middle + edge, tip, dye)
			l.leaf(head, tip, middle - edge, dye.darkened(0.15))
		l.ovoid(head + Vector3.UP * 0.04, Vector3(0.065, 0.055, 0.065), GOLD, CLAY, 2, 4)


func _basin(b: MapBuilder) -> void:
	var l := b.mesh()
	l.prism(Vector3.ZERO, Vector3.UP * 0.41, 2.42, 2.42, 12, STONE)
	l.prism(Vector3.UP * 0.41, Vector3.UP * 0.49, 2.18, 2.18, 12, TEAL.darkened(0.16))
	for i in 12:
		var a := TAU * i / 12.0
		var n := TAU * (i + 1) / 12.0
		var rim := Vector3(cos(a) * 2.27, 0.55, sin(a) * 2.27)
		l.prism(rim, Vector3(cos(n) * 2.27, 0.55, sin(n) * 2.27), 0.19, 0.19, 5, CREAM)
		if i % 3 == 0:
			l.ovoid(Vector3(rim.x * 0.72, 0.493, rim.z * 0.72), Vector3(0.22, 0.025, 0.14), MOSS, TEAL, 2, 5)
	l.prism(Vector3.UP * 0.48, Vector3.UP * 1.17, 0.48, 0.31, 8, CLAY)
	l.prism(Vector3.UP * 1.17, Vector3.UP * 1.32, 0.3, 0.68, 8, GOLD)
	b.add(l)
	b.solid(Vector3.UP * 0.27, Vector3(3.55, 0.55, 3.55))
	var water := b.mesh()
	for i in 5:
		var a := TAU * i / 5.0
		var p := Vector3(cos(a), 0.0, sin(a))
		water.prism(Vector3.UP * 1.31, p * 0.63 + Vector3.UP * 0.58, 0.033, 0.026, 4, Color("83dbce"))
	b.shine(water)
