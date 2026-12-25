@tool
class_name LowPoly
extends RefCounted
## Tiny flat-shaded mesh builder used for weapons that have no matching free model.
## Shapes are convex, so faces get their winding fixed automatically.

static var _body_material: ShaderMaterial
static var _material: StandardMaterial3D

var base := Transform3D.IDENTITY: # everything added goes through this, so a shape can be placed and turned
	set(value):
		base = value
		var determinant := value.basis.determinant()
		_normal_basis = value.basis.inverse().transposed() if absf(determinant) > 0.000001 else Basis.IDENTITY
		_mirrored = determinant < 0.0
## Merged flowers and shrubs carry their root in UV and their height above it in UV2.y.
## This lets every face of a plant bend from the same foot in flora_sway.gdshader.
## Plants are by far the most of what the graphics chip holds (Selvaria's were 130 MB), so theirs is written
## in Godot's packed form, 24 bytes a corner instead of 40 (LL-122).
var rooted := false
var plant_root := Vector3.ZERO:
	set(at):
		plant_root = at
		_root = Vector2(at.x, at.z)
		if _near: # (thinned) a little over half of the plants go into the mesh for near by
			var by_place := posmod(int(at.x * 97.0) + int(at.z * 57.0), 20)
			_plants = _near if by_place < 11 else _all
			_leaves = NEAR_PART * (0.45 + 0.05 * by_place) if by_place < 11 else 0.6 + 0.05 * (by_place - 11)
var _near: Plants
var _all := Plants.new()
var _plants := _all
var _root := Vector2.ZERO # where the plant stands
var _leaves := 1.0 # how far off it is still drawn, as a part of the way its kind is (vanish.gdshaderinc)
const NEAR_PART := 0.6 # those only drawn near by are gone by here
var _normal_basis := Basis.IDENTITY
## For what is built (MapBuilder.mesh): each face says in its colour's alpha what it is made of (Grain).
var grained := false
## What the shapes from here on are made of, where their colour does not tell (Grain.SHINGLES, ...; Grain.NONE for
## none); Grain.PLAIN leaves it to the colour again.
var stuff := Grain.PLAIN
## What a colour is taken for here, in place of what it would be: {Grain.STONE: Grain.PLASTER} for grey plaster.
var reads := {}
var _seen := Color(-1, 0, 0) # the last colour asked about, and its kind
var _seen_kind := 0
var fine := false # keeps the smallest faces: for things held close to the eye, with parts of a few millimetres
var _mirrored := false
var _st := SurfaceTool.new()


class Plants:
	var at := PackedVector3Array()
	var facing := PackedVector3Array()
	var colour := PackedColorArray()
	var root := PackedVector2Array()
	var high := PackedVector2Array()

	func commit() -> ArrayMesh:
		var m := ArrayMesh.new()
		if at.is_empty():
			return m
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = at
		a[Mesh.ARRAY_NORMAL] = facing
		a[Mesh.ARRAY_COLOR] = colour
		a[Mesh.ARRAY_TEX_UV] = root
		a[Mesh.ARRAY_TEX_UV2] = high
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		return m


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.roughness = 1.0
	return _material


## Plants drawn into this from now on go into two meshes: commit() gives those to be seen from afar, and
## commit_near() the rest, that only add to a thicket one stands by.
func thin_out() -> void:
	_near = Plants.new()


func commit_near() -> ArrayMesh:
	return _near.commit()


## The same, for creatures and what bodies wear: lit at the corners, and with the night's rim of light.
static func body_material() -> ShaderMaterial:
	if _body_material == null:
		_body_material = ShaderMaterial.new()
		_body_material.shader = load("res://assets/shaders/body.gdshader")
	return _body_material


func commit() -> ArrayMesh:
	var m := _all.commit() if rooted else _st.commit()
	if m.get_surface_count() > 0: # nothing drawn yet gives a mesh with no surface
		m.surface_set_material(0, material())
	return m


static func built() -> LowPoly:
	var l := LowPoly.new()
	l.grained = true
	return l


func _kind(col: Color) -> int:
	if stuff != Grain.PLAIN:
		return stuff
	if col != _seen:
		_seen = col
		_seen_kind = Grain.of(col)
	return _seen_kind if reads.is_empty() else int(reads.get(_seen_kind, _seen_kind))


## The alpha of a triangle nobody has said more about.
func _alpha(a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> float:
	var kind := _kind(col)
	if kind == Grain.WOOD or kind == Grain.BOARDS:
		return Grain.code(kind, n, base.basis * Grain.way_of(a, b, c))
	return Grain.code(kind)


func _tri(a: Vector3, b: Vector3, c: Vector3, centre: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < (0.0000000000001 if fine else 0.0000001):
		return
	if n.dot((a + b + c) / 3.0 - centre) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	n = (_normal_basis * n).normalized()
	if _mirrored:
		var t := b
		b = c
		c = t
	if rooted:
		_plant_face(a, b, c, col, col, col, n)
		return
	if grained and col.a == 1.0:
		col.a = _alpha(a, b, c, n, col)
	for v: Vector3 in [a, b, c]:
		_st.set_color(col)
		_st.set_normal(n)
		_st.add_vertex(base * v)


## A plant's triangle.
func _plant_face(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, n: Vector3) -> void:
	var to := _plants
	var pa := base * a
	var pb := base * b
	var pc := base * c
	to.at.append(pa)
	to.at.append(pb)
	to.at.append(pc)
	to.facing.append(n)
	to.facing.append(n)
	to.facing.append(n)
	to.colour.append(ca)
	to.colour.append(cb)
	to.colour.append(cc)
	to.root.append(_root)
	to.root.append(_root)
	to.root.append(_root)
	to.high.append(Vector2(_leaves, maxf(0.0, pa.y - plant_root.y)))
	to.high.append(Vector2(_leaves, maxf(0.0, pb.y - plant_root.y)))
	to.high.append(Vector2(_leaves, maxf(0.0, pc.y - plant_root.y)))


## A triangle whose corners each have their own colour, blended across it.
func _tri_shaded(a: Vector3, b: Vector3, c: Vector3, centre: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 0.0000001:
		return
	var swap := n.dot((a + b + c) / 3.0 - centre) < 0.0
	if swap:
		n = -n
	if _mirrored:
		swap = not swap
	n = (_normal_basis * n).normalized()
	if rooted:
		if swap:
			_plant_face(a, c, b, ca, cc, cb, n)
		else:
			_plant_face(a, b, c, ca, cb, cc, n)
		return
	if grained and ca.a == 1.0:
		ca.a = _alpha(a, b, c, n, ca)
		cb.a = ca.a
		cc.a = ca.a
	var corners := [[a, ca], [c, cc], [b, cb]] if swap else [[a, ca], [b, cb], [c, cc]]
	for corner: Array in corners:
		_st.set_color(corner[1])
		_st.set_normal(n)
		_st.add_vertex(base * (corner[0] as Vector3))


## How much darker the foot of something this tall is than its top. Walls, towers and cliffs stand
## in their own shade near the ground, which gives big flat faces depth at no cost on the phone:
## the shade is in the colours of the mesh. Small things are left alone.
const FOOT_SHADE := 0.26
static func foot_shade(tall: float) -> float:
	return FOOT_SHADE * smoothstep(1.4, 5.0, tall)


## `made_of`: this box's own grain, for want of a colour that tells (Grain; see `stuff`).
func box(centre: Vector3, size: Vector3, col: Color, rot_deg := Vector3.ZERO, made_of := Grain.PLAIN) -> LowPoly:
	if made_of == Grain.PLAIN:
		return turned_box(centre, size, col, Basis.from_euler(rot_deg * PI / 180.0))
	var was := stuff
	stuff = made_of
	turned_box(centre, size, col, Basis.from_euler(rot_deg * PI / 180.0))
	stuff = was
	return self


## A box turned by any rotation, for shapes that are not lined up with the world.
func turned_box(centre: Vector3, size: Vector3, col: Color, turn: Basis) -> LowPoly:
	var h := size * 0.5
	var p: Array[Vector3] = []
	var shade := foot_shade(size.y * base.basis.get_scale().y) if absf((base.basis * turn).y.normalized().y) > 0.9 else 0.0
	var low := col.darkened(shade) if shade > 0.001 else col
	var tint: Array[Color] = []
	for x: float in [-h.x, h.x]:
		for y: float in [-h.y, h.y]:
			for z: float in [-h.z, h.z]:
				p.append(centre + turn * Vector3(x, y, z))
				tint.append(low if y < 0.0 else col)
	var kind := _kind(col) if grained and col.a == 1.0 and not rooted else Grain.NONE
	for f: Array in [[0, 1, 3, 2, 0, -1.0], [4, 5, 7, 6, 0, 1.0], [0, 1, 5, 4, 1, -1.0], [2, 3, 7, 6, 1, 1.0], [0, 2, 6, 4, 2, -1.0], [1, 3, 7, 5, 2, 1.0]]:
		if kind > Grain.NONE:
			var alpha := _box_grain(kind, size, turn, f[4], f[5])
			col.a = alpha
			for i in 4:
				tint[f[i]].a = alpha
		if shade > 0.001:
			_tri_shaded(p[f[0]], p[f[1]], p[f[2]], centre, tint[f[0]], tint[f[1]], tint[f[2]])
			_tri_shaded(p[f[0]], p[f[2]], p[f[3]], centre, tint[f[0]], tint[f[2]], tint[f[3]])
		else:
			_tri(p[f[0]], p[f[1]], p[f[2]], centre, col)
			_tri(p[f[0]], p[f[2]], p[f[3]], centre, col)
	return self


const BOARD := 0.6 # metres: wider than this it is made of boards, not one piece
const WALL := 1.3 # and stone larger than this each way is laid in blocks

## The grain of a box's face at one end of one of its axes.
func _box_grain(kind: int, size: Vector3, turn: Basis, axis: int, end: float) -> float:
	var one := (axis + 1) % 3
	var two := (axis + 2) % 3
	var long := one if size[one] >= size[two] else two
	var least := minf(size[one], size[two])
	if kind == Grain.WOOD and least > BOARD:
		kind = Grain.BOARDS
	elif kind == Grain.STONE and stuff == Grain.PLAIN and not reads.has(Grain.STONE) and least > WALL:
		kind = Grain.BLOCKS
	if kind != Grain.WOOD and kind != Grain.BOARDS:
		return Grain.code(kind)
	return Grain.code(kind, (_normal_basis * turn[axis] * end).normalized(), base.basis * turn[long])



## A flat triangle visible from both sides (roof gables).
func gable(a: Vector3, b: Vector3, c: Vector3, col: Color) -> LowPoly:
	var n := (b - a).cross(c - a).normalized()
	var mid := (a + b + c) / 3.0
	_tri(a, b, c, mid - n, col)
	_tri(a, b, c, mid + n, col)
	return self


## One face for materials with culling disabled, such as foliage. Duplicating its back face
## would draw the same pixels twice and double vertex work for every plant instance.
func leaf(a: Vector3, b: Vector3, c: Vector3, col: Color) -> LowPoly:
	var n := (b - a).cross(c - a).normalized()
	_tri(a, b, c, (a + b + c) / 3.0 - n, col)
	return self


## An egg or a plump body: an ellipsoid with radii on its own axes (turned by `turn`), faceted into
## `lat` bands and `lon` sides, shading from `col` on top to `under` beneath.
func ovoid(centre: Vector3, radii: Vector3, col: Color, under: Color, lat := 5, lon := 10, turn := Basis.IDENTITY) -> LowPoly:
	var rows: Array[Array] = []
	for i in lat + 1:
		var th := PI * i / lat
		var row: Array[Vector3] = []
		for j in lon:
			var ph := TAU * j / lon + (PI / lon if i % 2 == 1 else 0.0)
			row.append(centre + turn * Vector3(sin(th) * cos(ph) * radii.x, cos(th) * radii.y, sin(th) * sin(ph) * radii.z))
		rows.append(row)
	for i in lat:
		var c0 := col.lerp(under, float(i) / lat)
		var c1 := col.lerp(under, float(i + 1) / lat)
		for j in lon:
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][(j + 1) % lon]
			var c: Vector3 = rows[i + 1][j]
			var d: Vector3 = rows[i + 1][(j + 1) % lon]
			_tri_shaded(a, b, c, centre, c0, c0, c1)
			_tri_shaded(b, d, c, centre, c0, c1, c1)
	return self


## A tube or cone from a to b. Set rb to 0 for a point. `closed`: 1 for its end at a, 2 for that at b, and nothing for
## one whose ends are never seen.
func prism(a: Vector3, b: Vector3, ra: float, rb: float, sides: int, col: Color, closed := 3) -> LowPoly:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.UP)
	if side.length_squared() < 0.001:
		side = axis.cross(Vector3.RIGHT)
	side = side.normalized()
	var up := side.cross(axis)
	var centre := (a + b) * 0.5
	var kind := _kind(col) if grained and col.a == 1.0 and not rooted else Grain.NONE
	if kind == Grain.STONE and stuff == Grain.PLAIN and not reads.has(Grain.STONE) and minf(ra, rb) > 0.8 and a.distance_to(b) > WALL:
		kind = Grain.BLOCKS
	var ends := col
	if kind == Grain.BLOCKS:
		ends.a = Grain.code(Grain.STONE)
	var way := base.basis * axis
	for i in sides:
		if kind > Grain.NONE:
			var mid := TAU * (i + 0.5) / sides
			col.a = Grain.code(kind, (_normal_basis * (side * cos(mid) + up * sin(mid) + axis * ((ra - rb) / maxf(0.01, a.distance_to(b))))).normalized(), way)
		var t0 := TAU * i / sides
		var t1 := TAU * (i + 1) / sides
		var d0 := side * cos(t0) + up * sin(t0)
		var d1 := side * cos(t1) + up * sin(t1)
		_tri(a + d0 * ra, a + d1 * ra, b + d0 * rb, centre, col)
		_tri(a + d1 * ra, b + d1 * rb, b + d0 * rb, centre, col)
		if closed & 1:
			_tri(a, a + d0 * ra, a + d1 * ra, centre, ends)
		if closed & 2 and rb > 0.0:
			_tri(b, b + d0 * rb, b + d1 * rb, centre, ends)
	return self
