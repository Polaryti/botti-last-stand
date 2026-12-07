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
##   lodge_antlers: a stag's antlered skull on its board, hung over a lodge's door, facing out (+Z).
##   falls: where the stream drops into its gorge, from the first point of `course` (the lip) to the last
##     (the foot), `wide` metres across: white water pouring down, a pool of foam at the foot, spray
##     rising, and the roar of it.
##   ruined_tower: an old round watchtower, `wide` metres round and `size` tall as it once stood: its
##     top broken, ivy up its stones, fallen blocks at its foot.
##   flora: the whole island planted from its land (SelvaFlora.plant_island), `size` metres round the
##     middle. Place it last, after everything it has to grow round.

const STREAM_DEPTH := 0.38 # how far the water stands above the stream bed
const STREAM_BANK := 6.5 # how far the cut blends back into the land either side: gentle enough to climb out anywhere

@export_enum("stream", "lake", "thicket", "sanctuary", "heart_oak", "glade", "clearing", "springbough", "flora", "trophy_hall", "lodge_antlers", "falls", "ruined_tower") var kind := "thicket":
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
			_fire_ring(b)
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
		"ruined_tower":
			_ruined_tower(b)
		"falls":
			if not b.is_preview:
				_falls(b)
		"lodge_antlers":
			var trophy := MeshInstance3D.new()
			trophy.mesh = SelvaGear.trophy_mesh()
			b.w.add_child(trophy)
			trophy.global_transform = b.xf * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.85), Vector3(0, 2.8, 0.06) - SelvaGear.TROPHY_MIDDLE * 0.85)
		"trophy_hall":
			if not b.is_preview:
				b.w.trophy_hall_gate = b.xf
			else:
				b.w.show_spot("place", "Trophy Hall gate", b.xf.origin)


## The Ruined Tower: a squat core of mossy stone, its top broken into a ring of uneven wall stubs with a
## gap, slits for windows, ivy climbing it and blocks fallen round its foot. Like any tower it stands
## clear of the fog, and its top is a perch.
func _ruined_tower(b: MapBuilder) -> void:
	var radius := wide
	var h := size
	var stone := Color(0.42, 0.43, 0.4)
	var ivy := Color(0.2, 0.34, 0.15)
	var r := RandomNumberGenerator.new()
	r.seed = 5150
	var l := b.mesh()
	var core := h * 0.68
	l.prism(Vector3.ZERO, Vector3.UP * core, radius, radius * 0.94, 10, stone.darkened(0.04))
	l.prism(Vector3.UP * 0.0, Vector3.UP * 0.6, radius * 1.08, radius * 1.02, 10, stone.darkened(0.12)) # its footing
	# The broken top: wall stubs round the rim, each its own height, two fallen away.
	for k in 10:
		if k == 3 or k == 4:
			continue
		var a := TAU * (k + 0.5) / 10.0
		var tall := h * (0.08 + 0.32 * absf(sin(k * 1.9 + 0.7)))
		var at := Vector3(cos(a) * radius * 0.86, core + tall * 0.5, sin(a) * radius * 0.86)
		l.box(at, Vector3(2.0 * radius * sin(PI / 10.0) + 0.05, tall, 0.75), stone.darkened(r.randf_range(0.0, 0.1)), Vector3(0, -rad_to_deg(a) + 90.0, 0))
	l.ovoid(Vector3.UP * (core + 0.1), Vector3(radius * 0.7, 0.4, radius * 0.7), stone.darkened(0.2), stone.darkened(0.35), 2, 9) # rubble in the top
	# Slits for windows, at two heights.
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		for y: float in [core * 0.4, core * 0.78]:
			l.box(Vector3(cos(a) * (radius * 0.97), y, sin(a) * (radius * 0.97)), Vector3(0.22, 1.1, 0.3), Color(0.06, 0.06, 0.07), Vector3(0, -rad_to_deg(a) + 90.0, 0))
	# Ivy, thick on the north side, and trailing.
	for k in 16:
		var a := r.randf_range(-PI, 0.4)
		var y := r.randf_range(0.5, core * 0.95)
		var at := Vector3(cos(a) * radius * 0.98, y, sin(a) * radius * 0.98)
		l.ovoid(at, Vector3(0.9, 1.2, 0.9) * r.randf_range(0.6, 1.1), ivy.lightened(r.randf_range(0.0, 0.1)), ivy.darkened(0.3), 2, 7)
		if k % 3 == 0:
			l.prism(at, at + Vector3(0, -r.randf_range(1.0, 2.2), 0), 0.12, 0.04, 4, ivy)
	# Blocks fallen from the top, lying round its foot.
	for k in 9:
		var a := r.randf_range(0.0, TAU)
		var at := Vector3(cos(a), 0.25, sin(a)) * radius * r.randf_range(1.3, 2.4)
		at.y = 0.25
		l.box(at, Vector3(r.randf_range(0.6, 1.2), 0.5, r.randf_range(0.5, 0.9)), stone.darkened(r.randf_range(0.0, 0.15)), Vector3(r.randf_range(-12, 12), r.randf_range(0, 180), r.randf_range(-12, 12)))
		if k % 2 == 0:
			l.ovoid(at + Vector3.UP * 0.28, Vector3(0.4, 0.1, 0.35), Color(0.24, 0.38, 0.16), Color(0.16, 0.26, 0.1), 2, 6)
	b.add(l).material_override = b.no_fog()
	b.solid(Vector3.UP * core * 0.5, Vector3(radius * 1.6, core, radius * 1.6))
	if not b.is_preview:
		b.w.perches.append(b.xf * (Vector3.UP * (core + 0.6)))


## The falls: a sheet of white water over the stream's own water down the drop, foam at the foot, spray
## going up and the roar of it, heard from 45 m.
func _falls(b: MapBuilder) -> void:
	var points := _course(b.xf)
	if points.size() < 2:
		return
	var lip := points[0]
	var foot := points[points.size() - 1]
	var down := Vector3(foot.x - lip.x, 0, foot.z - lip.z).normalized()
	var side := down.cross(Vector3.UP) * (wide * 0.5 + 0.3)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 12
	var rows: Array[Vector3] = []
	for k in STEPS + 1:
		var f := float(k) / STEPS
		var at := lip.lerp(foot, f)
		at.y = b.terrain.ground_height(at.x, at.z) + STREAM_DEPTH + 0.06
		rows.append(at)
	for k in STEPS:
		var a := rows[k]
		var c := rows[k + 1]
		var corners := [[a + side, 0.0, float(k) / STEPS], [a - side, 1.0, float(k) / STEPS], [c + side, 0.0, float(k + 1) / STEPS], [c - side, 1.0, float(k + 1) / STEPS]]
		for q: int in [0, 2, 1, 1, 2, 3]:
			var v: Array = corners[q]
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
	var sheet := MeshInstance3D.new()
	sheet.mesh = st.commit()
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/falls_foam.gdshader")
	sheet.material_override = look
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.w.add_child(sheet)
	# The pool of foam at the foot, a little past where the water lands.
	var pool := rows[STEPS] + down * 1.2
	var l := LowPoly.new()
	var r := RandomNumberGenerator.new()
	r.seed = 9090
	for k in 16:
		var a := TAU * k / 16.0 + r.randf_range(-0.2, 0.2)
		var at := pool + Vector3(cos(a) * r.randf_range(0.3, 2.0), 0.0, sin(a) * r.randf_range(0.3, 1.8))
		l.ovoid(at, Vector3(r.randf_range(0.25, 0.55), 0.03, r.randf_range(0.2, 0.45)), Color(0.86, 0.92, 0.94), Color(0.72, 0.82, 0.86), 2, 9)
	var froth := MeshInstance3D.new()
	froth.mesh = l.commit()
	var white := StandardMaterial3D.new()
	white.vertex_color_use_as_albedo = true
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.albedo_color = Color(1, 1, 1, 0.55)
	froth.material_override = white
	froth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.w.add_child(froth)
	# Spray going up from the foot.
	if Game.quality > 0:
		var spray := CPUParticles3D.new()
		spray.amount = 18
		spray.lifetime = 2.2
		spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		spray.emission_sphere_radius = wide * 0.5
		spray.direction = Vector3.UP
		spray.spread = 35.0
		spray.initial_velocity_min = 0.6
		spray.initial_velocity_max = 1.4
		spray.gravity = Vector3(0, 0.15, 0)
		spray.scale_amount_min = 1.2
		spray.scale_amount_max = 2.4
		var puff := QuadMesh.new()
		puff.size = Vector2(1.0, 1.0)
		var mist := StandardMaterial3D.new()
		mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mist.blend_mode = BaseMaterial3D.BLEND_MODE_ADD # (the glow sprite is dark under its alpha)
		mist.albedo_texture = load("res://assets/sprites/glow.png")
		mist.albedo_color = Color(0.7, 0.75, 0.8, 0.3)
		mist.vertex_color_use_as_albedo = true
		puff.material = mist
		spray.mesh = puff
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.0))
		fade.add_point(0.25, Color(1, 1, 1, 1.0))
		fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0.0))
		spray.color_ramp = fade
		b.w.add_child(spray)
		spray.global_position = rows[STEPS] + Vector3.UP * 0.4
	# The roar, heard from 45 m, louder the nearer.
	var roar := AudioStreamPlayer3D.new()
	var stream := load("res://assets/sounds/falls_roar.ogg") as AudioStreamOggVorbis
	if stream:
		stream = stream.duplicate() as AudioStreamOggVorbis
		stream.loop = true
		roar.stream = stream
		roar.bus = "Sounds"
		roar.unit_size = 8.0
		roar.max_distance = 45.0
		roar.volume_db = -4.0
		roar.autoplay = true
		b.w.add_child(roar)
		roar.global_position = lip.lerp(foot, 0.6)


## A lodge's hearth: a ring of mossy stones round old ash and charred logs, an iron tripod over it.
## The lit lodge's fire burns in it (SelvaHunt).
func _fire_ring(b: MapBuilder) -> void:
	var l := b.mesh()
	var r := RandomNumberGenerator.new()
	r.seed = hash(b.xf.origin)
	var stone := Color(0.36, 0.37, 0.34)
	for k in 11:
		var a := TAU * k / 11.0 + r.randf_range(-0.1, 0.1)
		var at := Vector3(cos(a), 0.08, sin(a)) * 1.15
		l.ovoid(at, Vector3(0.3, 0.2, 0.26) * r.randf_range(0.8, 1.15), stone.darkened(r.randf_range(0.0, 0.15)), stone.darkened(0.35), 2, 6)
		if k % 3 == 0:
			l.ovoid(at + Vector3.UP * 0.14, Vector3(0.16, 0.06, 0.14), Color(0.24, 0.36, 0.16), Color(0.16, 0.26, 0.1), 2, 5) # moss
	l.ovoid(Vector3(0, 0.02, 0), Vector3(0.95, 0.05, 0.95), Color(0.2, 0.19, 0.18), Color(0.12, 0.11, 0.1), 2, 10) # ash
	for k in 4:
		var a := k * PI * 0.5 + 0.4
		l.prism(Vector3(cos(a), 0.12, sin(a)) * 0.75, Vector3(cos(a + PI), 0.22, sin(a + PI)) * 0.15, 0.08, 0.07, 6, Color(0.16, 0.12, 0.1))
	for k in 3:
		var a := TAU * k / 3.0
		l.prism(Vector3(cos(a), 0.0, sin(a)) * 1.0, Vector3(0, 1.6, 0), 0.03, 0.025, 4, Color(0.22, 0.22, 0.24)) # the tripod
	l.prism(Vector3(0, 1.6, 0), Vector3(0, 1.05, 0), 0.01, 0.01, 3, Color(0.22, 0.22, 0.24))
	l.ovoid(Vector3(0, 0.92, 0), Vector3(0.22, 0.16, 0.22), Color(0.18, 0.18, 0.19), Color(0.1, 0.1, 0.11), 3, 8) # the pot
	b.add(l)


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
