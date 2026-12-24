class_name GelmarIce
extends Node3D
## The three fields of ice before Gelmar's gates (docs/GELMAR.md), each a mesh of floes over black water that
## breaks and freezes again (sea_ice.gdshader), and the sea ice round them. When a field opens its cells of the
## grid shut, so nothing plans a way over it. Which breaks and when is the siege's business (GelmarSiege).

const FLOE := 4.3
const TILT := 1.6 # seconds in which a field comes apart
const KNIT := 5.0 # and in which it freezes over

var world: World
var broken := PackedFloat32Array([0.0, 0.0, 0.0]) # how it looks
var open: Array[bool] = [false, false, false]
var _looks: Array[ShaderMaterial] = []
var _cells: Array = [[], [], []]


static func look() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/sea_ice.gdshader")
	m.set_shader_parameter("under", load("res://assets/sprites/under_ice.png"))
	m.set_shader_parameter("clouds", World.CLOUDS)
	return m


func _init(w: World) -> void:
	world = w
	name = "SeaIce"


func _ready() -> void:
	_still()
	for g in 3:
		_field(g)


## The cells of each field, once everything on the map has blocked its own.
func learn() -> void:
	var far := int(GelmarLand.FIELD_FAR) + 1
	for z in range(-far, far + 1):
		for x in range(-far, far + 1):
			var at := Vector3(x + 0.5, 0, z + 0.5)
			var g := GelmarLand.field_at(at)
			if g >= 0:
				var c := world.grid.to_cell(at)
				if world.grid.is_free(c):
					(_cells[g] as Array).append(c)


func set_open(g: int, on: bool) -> void:
	if open[g] == on:
		return
	open[g] = on
	world.grid.hold()
	for c: Vector2i in _cells[g]:
		world.grid.shut(c, on)
	world.grid.let_go()


func set_cracking(g: int, how: float) -> void:
	if not _looks.is_empty():
		_looks[g].set_shader_parameter("cracking", how)


func _process(delta: float) -> void:
	for g in 3:
		var want := 1.0 if open[g] else 0.0
		if broken[g] == want:
			continue
		broken[g] = move_toward(broken[g], want, delta / (TILT if open[g] else KNIT))
		_looks[g].set_shader_parameter("broken", broken[g])


static func _snow_at(p: Vector3) -> float:
	var far := Vector2(p.x, p.z).length()
	var by_ridge := absf(angle_difference(GelmarLand.bearing_of(p), GelmarLand.GATES[GelmarLand.third(p)]))
	return clampf(maxf(1.15 - (far - 58.0) / 5.5, maxf((far - 92.0) / 26.0, (by_ridge - 0.86) * 5.0)), 0.0, 1.0)


## The shore, the ring where armies gather, and the sea beyond to where the fog takes it.
func _still() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = [[55.0, 57.0, 59.0, GelmarLand.FIELD_NEAR], [GelmarLand.FIELD_FAR, 96.0, 106.0, 118.0, 140.0, 190.0, 300.0]]
	const AROUND := 96
	for band: Array in rings:
		for r in band.size() - 1:
			for i in AROUND:
				var a := TAU * i / AROUND
				var e := TAU * (i + 1) / AROUND
				var q := [GelmarLand.at(a, band[r]), GelmarLand.at(a, band[r + 1]), GelmarLand.at(e, band[r + 1]), GelmarLand.at(e, band[r])]
				for k: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(Color(_snow_at(q[k]), 0.0, 0.0, 1.0))
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2.ZERO)
					st.set_uv2(Vector2.ZERO)
					st.add_vertex((q[k] as Vector3) + Vector3.UP * 0.03)
	var mi := MeshInstance3D.new()
	mi.name = "Sea"
	mi.mesh = st.commit()
	mi.material_override = look()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _field(g: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5150 + g
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(p: Vector3, col: Color, middle: Vector2, own: Vector2, up := Vector3.UP) -> void:
		st.set_color(col)
		st.set_normal(up)
		st.set_uv(middle)
		st.set_uv2(own)
		st.add_vertex(p)
	# The black water.
	var a0 := GelmarLand.GATES[g] - PI / 3.0
	for i in 24:
		var a := a0 + TAU / 3.0 * i / 24
		var e := a0 + TAU / 3.0 * (i + 1) / 24
		var q := [GelmarLand.at(a, GelmarLand.FIELD_NEAR - 0.5, -0.75), GelmarLand.at(a, GelmarLand.FIELD_FAR + 0.5, -0.75), GelmarLand.at(e, GelmarLand.FIELD_FAR + 0.5, -0.75), GelmarLand.at(e, GelmarLand.FIELD_NEAR - 0.5, -0.75)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			put.call(q[k], Color(0, 0, 0, 0), Vector2.ZERO, Vector2.ZERO)
	# The floes: a jittered net between the shore and the far edge, some of them split across.
	var rows := roundi((GelmarLand.FIELD_FAR - GelmarLand.FIELD_NEAR) / FLOE)
	var cols := roundi(TAU / 3.0 * (GelmarLand.FIELD_NEAR + GelmarLand.FIELD_FAR) * 0.5 / FLOE)
	var net: Array = []
	for j in rows + 1:
		var line: Array[Vector3] = []
		for i in cols + 1:
			var far := lerpf(GelmarLand.FIELD_NEAR, GelmarLand.FIELD_FAR, float(j) / rows)
			var a := a0 + TAU / 3.0 * i / cols
			if j > 0 and j < rows:
				far += r.randf_range(-0.34, 0.34) * FLOE
			if i > 0 and i < cols:
				a += r.randf_range(-0.34, 0.34) * FLOE / far
			line.append(GelmarLand.at(a, far, 0.03))
		net.append(line)
	var middle_of_all := GelmarLand.at(GelmarLand.GATES[g], 74.0)
	for j in rows:
		for i in cols:
			var q: Array[Vector3] = [net[j][i], net[j + 1][i], net[j + 1][i + 1], net[j][i + 1]]
			var parts: Array = [q] if r.randf() < 0.45 else ([[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if r.randf() < 0.5 else [[q[0], q[1], q[3]], [q[1], q[2], q[3]]])
			for part: Array in parts:
				var c := Vector3.ZERO
				for p: Vector3 in part:
					c += p
				c /= part.size()
				var own := Vector2(clampf(c.distance_to(middle_of_all) / 52.0 + r.randf_range(-0.12, 0.12), 0.0, 1.0), r.randf())
				var mid := Vector2(c.x, c.z)
				var inner: Array[Vector3] = []
				for p: Vector3 in part:
					inner.append(p.lerp(c, 0.16 / maxf(p.distance_to(c), 0.5)))
				for k in part.size():
					var n := (k + 1) % part.size()
					# The face, a thin lip round it that shows where it will break, and its thickness.
					put.call(c, Color(_snow_at(c), 0, 0, 1), mid, own)
					put.call(inner[k], Color(_snow_at(inner[k]), 0, 0, 1), mid, own)
					put.call(inner[n], Color(_snow_at(inner[n]), 0, 0, 1), mid, own)
					for t: Array in [[inner[k], 0.0], [part[k], 1.0], [part[n], 1.0], [inner[k], 0.0], [part[n], 1.0], [inner[n], 0.0]]:
						put.call(t[0], Color(_snow_at(t[0]), t[1], 0, 1), mid, own)
					var out: Vector3 = ((part[n] as Vector3) - (part[k] as Vector3)).cross(Vector3.UP).normalized()
					if out.dot((part[k] as Vector3) - c) < 0.0:
						out = -out
					var low := Vector3.DOWN * 0.55
					for t: Vector3 in [part[k], (part[k] as Vector3) + low, (part[n] as Vector3) + low, part[k], (part[n] as Vector3) + low, part[n]]:
						put.call(t, Color(0, 0.6, 0, 1), mid, own, out)
	var mi := MeshInstance3D.new()
	mi.name = "Field%d" % g
	mi.mesh = st.commit()
	var m := look()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	add_child(mi)
	_looks.append(m)
