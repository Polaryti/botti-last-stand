@tool
class_name MapSelva
extends MapPiece
## A piece of Selvaria, the forest island of Venadora, goddess of the hunt (docs/SELVARIA.md), drawn by
## code (scripts/map/selva_flora.gd):
##   stream: the island's stream, along `course` (points in the map's own space, each at the height of
##     the stream bed there), `wide` metres across. It cuts its bed into the land and runs shallow
##     enough to wade: anyone can cross it anywhere.
##   lake: a shallow lake `size` metres across (`wide` deep, its floor at this piece's height).
##   thicket: undergrowth `size` metres across, deep enough to hide in: fern, bramble and hazel.
##   sanctuary: one of the five hunting lodges' hearths. `lodge` is which, `title` its name.
##   heart_oak: the vast oak in the central glade, `size` metres tall.
##   glade: ground `size` metres across where no tree grows, though grass and flowers do.
##   clearing: ground `size` metres across where nothing grows at all: a floor, a way in.
##   springbough: where a Springbough is set beside a trail, its noose laid across the path in front of
##     it (+Z) (Director.set_snares).
##   trophy_hall: the Trophy Hall's gate, in the gap in its wall, facing out (+Z) (SelvaHall).
##   flora: the whole island planted from its land (SelvaFlora.plant_island), `size` metres round the
##     middle. Place it last, after everything it has to grow round.

const STREAM_DEPTH := 0.38 # how far the water stands above the stream bed
const STREAM_BANK := 6.5 # how far the cut blends back into the land either side: gentle enough to climb out anywhere

@export_enum("stream", "lake", "thicket", "sanctuary", "heart_oak", "glade", "clearing", "springbough", "flora", "trophy_hall") var kind := "thicket":
	set(v):
		kind = v
		refresh()
## How big it is: a lake's breadth, a thicket's breadth, the Heart Oak's height, how far the flora reaches.
@export var size := 8.0:
	set(v):
		size = v
		refresh()
## A stream's width, or a lake's depth.
@export var wide := 3.0:
	set(v):
		wide = v
		refresh()
## The stream's course, bed height and all, in the map's own space.
@export var course := PackedVector3Array():
	set(v):
		course = v
		refresh()
## Which hunting lodge a sanctuary is (0 to 4), and its name.
@export var lodge := 0
@export var title := ""


func shapes_land() -> bool:
	return kind in ["stream", "lake"]


func land(t: Terrain, at: Transform3D) -> void:
	match kind:
		"stream":
			var points := _course(at)
			if points.size() < 2:
				return
			t.cut(points, wide * 0.5 + 0.4, STREAM_BANK)
			for i in points.size() - 1:
				t.add_stream(Vector2(points[i].x, points[i].z), Vector2(points[i + 1].x, points[i + 1].z), wide * 0.5)
		"lake":
			# The floor is levelled well inside the water's edge, so the shore always rises above the
			# water before the water ends, even across the square floor's corners.
			var c := Vector2(at.origin.x, at.origin.z)
			t.level(c, Vector2(size, size) * 0.3, 0.0, at.origin.y, size * 0.11)
			t.add_pool(c, size * 0.5 - 1.0)


func _course(at: Transform3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in course:
		out.append(at * p)
	return out


func build(b: MapBuilder) -> void:
	match kind:
		"stream": _stream(b)
		"lake": _lake(b)
		"thicket":
			if not b.is_preview:
				b.w.thickets.append(Vector3(b.xf.origin.x, b.xf.origin.z, size * 0.5))
			SelvaFlora.thicket(b, size)
		"sanctuary":
			b._plant_clearings.append(Vector3(b.xf.origin.x, b.xf.origin.z, 5.0))
			if not b.is_preview:
				b.w.sanctuary_spots.append({"lodge": lodge, "name": title, "at": b.xf.origin})
			else:
				b.w.show_spot("place", title, b.xf.origin)
		"heart_oak":
			b._plant_clearings.append(Vector3(b.xf.origin.x, b.xf.origin.z, size * 0.22))
			SelvaFlora.heart_oak(b, size)
			if not b.is_preview:
				b.w.heart_oak_at = b.xf.origin
		"glade":
			b.tree_clearings.append(Vector3(b.xf.origin.x, b.xf.origin.z, size * 0.5))
		"clearing":
			b._plant_clearings.append(Vector3(b.xf.origin.x, b.xf.origin.z, size * 0.5))
		"springbough":
			b._plant_clearings.append(Vector3(b.xf.origin.x, b.xf.origin.z, 1.2))
			if not b.is_preview:
				b.w.springbough_spots.append(b.xf)
			else:
				b.w.show_spot("hill", "springbough", b.xf.origin)
		"flora":
			if not b.is_preview:
				SelvaFlora.plant_island(b, size)
		"trophy_hall":
			if not b.is_preview:
				b.w.trophy_hall_gate = b.xf
			else:
				b.w.show_spot("place", "Trophy Hall gate", b.xf.origin)


## The stream: a dark ribbon of water lying in its bed, flowing from the first point to the last.
func _stream(b: MapBuilder) -> void:
	var points := _course(b.xf)
	if points.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Wider than the bed: the cut's banks rise through the water's height a metre or so beyond the bed's
	# edge, and the water has to run into them, not stop short over lower ground.
	var half := wide * 0.5 + 0.4 + STREAM_BANK * 0.4
	var run := 0.0
	# Resample the course every metre or so, so the water follows the bed down its slopes.
	var line: Array[Vector3] = []
	for i in points.size() - 1:
		var a := points[i]
		var e := points[i + 1]
		var steps := maxi(1, int(ceil(Vector2(e.x - a.x, e.z - a.z).length() / 1.5)))
		for k in steps:
			line.append(a.lerp(e, float(k) / steps))
	line.append(points[points.size() - 1])
	for i in line.size() - 1:
		var a := line[i]
		var e := line[i + 1]
		var dir := Vector2(e.x - a.x, e.z - a.z)
		var length := dir.length()
		if length < 0.01:
			continue
		var side := dir.normalized().orthogonal() * half
		var prev_side := side
		if i > 0:
			var before := Vector2(a.x - line[i - 1].x, a.z - line[i - 1].z)
			if before.length() > 0.01:
				prev_side = (before.normalized() + dir.normalized()).normalized().orthogonal() * half
		var ya := a.y + STREAM_DEPTH
		var ye := e.y + STREAM_DEPTH
		var corners := [[Vector3(a.x + prev_side.x, ya, a.z + prev_side.y), 0.0, run], [Vector3(a.x - prev_side.x, ya, a.z - prev_side.y), 1.0, run],
			[Vector3(e.x + side.x, ye, e.z + side.y), 0.0, run + length], [Vector3(e.x - side.x, ye, e.z - side.y), 1.0, run + length]]
		for q: int in [0, 2, 1, 1, 2, 3]:
			var v: Array = corners[q]
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
		run += length
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var water := ShaderMaterial.new()
	water.shader = load("res://assets/shaders/water.gdshader")
	water.set_shader_parameter("ripple", 0.6)
	mi.material_override = water
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.w.add_child(mi)
	for p: Vector3 in line:
		b._plant_clearings.append(Vector3(p.x, p.z, wide * 0.5 + 0.8))


## The lake: a disc of still water over a level floor.
func _lake(b: MapBuilder) -> void:
	var c := b.xf.origin
	var r := size * 0.5
	var y := c.y + wide
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 28
	for n in SEGMENTS:
		var a0 := TAU * n / SEGMENTS
		var a1 := TAU * (n + 1) / SEGMENTS
		for p: Vector3 in [Vector3(c.x, y, c.z), Vector3(c.x + cos(a1) * r, y, c.z + sin(a1) * r), Vector3(c.x + cos(a0) * r, y, c.z + sin(a0) * r)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5 + (p.x - c.x) / (r * 2.0), p.z))
			st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var water := ShaderMaterial.new()
	water.shader = load("res://assets/shaders/island_water.gdshader")
	water.set_shader_parameter("pool_origin", Vector2(c.x, c.z))
	water.set_shader_parameter("pool_radius", r)
	mi.material_override = water
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.w.add_child(mi)
	b._plant_clearings.append(Vector3(c.x, c.z, r + 0.5))


## Half its extent along its own X and Z, where it meets the ground (MapBuilder.settle).
func footprint() -> Vector2:
	match kind:
		"heart_oak": return Vector2(size * 0.08, size * 0.08)
	return Vector2.ZERO
