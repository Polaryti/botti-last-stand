class_name EndinsGrown
## What is sown on Endins, a mesh of each: sunflowers taller than a man, which look up at the sun by day and hang their
## heads by night (sunflower.gdshader), lavender and rice.

static var _made := {}


## Its head hangs from the top of its stem: what moves with it has UV2.x = 1, and its petals UV2.y = 1.
static func sunflower(full: bool) -> Mesh:
	var key := "sunflower%s" % full
	if _made.has(key):
		return _made[key]
	var green := Color(0.23, 0.4, 0.13)
	var body := LowPoly.new()
	body.prism(Vector3(0, -0.3, 0), Vector3(0, 3.4, 0.05), 0.085, 0.055, 5 if full else 3, green)
	for k in (5 if full else 2):
		var a := k * 2.4
		var y := 0.7 + k * (0.5 if full else 1.2)
		var d := Vector3(sin(a), 0, cos(a))
		var s := d.cross(Vector3.UP) * 0.3
		var tip := d * 1.1 + Vector3.UP * (y - 0.12)
		var rise := Vector3.UP * (y + 0.22)
		body.gable(Vector3(0, y, 0), d * 0.6 + s + rise, tip, green.lightened(0.07))
		body.gable(Vector3(0, y, 0), d * 0.6 - s + rise, tip, green.darkened(0.06))
	var head := LowPoly.new()
	var c := Vector3(0, 0.34, 0.36)
	head.prism(Vector3.ZERO, c, 0.055, 0.07, 4, green)
	head.prism(c - Vector3(0, 0, 0.14), c - Vector3(0, 0, 0.02), 0.16, 0.44, 8 if full else 5, green.lightened(0.05)) # the cup behind it
	head.prism(c - Vector3(0, 0, 0.02), c + Vector3(0, 0, 0.12), 0.44, 0.36, 10 if full else 6, Color(0.25, 0.14, 0.06))
	if full:
		head.prism(c + Vector3(0, 0, 0.1), c + Vector3(0, 0, 0.16), 0.22, 0.15, 8, Color(0.45, 0.3, 0.1))
	var petals := LowPoly.new()
	for ring in (2 if full else 1):
		var n := 11 if full else 9
		for k in n:
			var a := TAU * (k + 0.5 * ring) / n
			var wide := TAU / n * 0.62
			var long := 1.12 - 0.16 * ring
			var out := c + Vector3(sin(a), cos(a), 0) * long + Vector3(0, 0, 0.04 + 0.14 * ring)
			var l_ := c + Vector3(sin(a - wide), cos(a - wide), 0) * 0.66 + Vector3(0, 0, 0.05 + 0.05 * ring)
			var r_ := c + Vector3(sin(a + wide), cos(a + wide), 0) * 0.66 + Vector3(0, 0, 0.05 + 0.05 * ring)
			var foot := c + Vector3(sin(a), cos(a), 0) * 0.32 + Vector3(0, 0, 0.03)
			var tone := Color(1.0, 0.74, 0.1) if ring == 0 else Color(1.0, 0.85, 0.22)
			petals.gable(foot, l_, out, tone)
			petals.gable(foot, out, r_, tone.darkened(0.08))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[body, Vector2.ZERO], [head, Vector2(1, 0)], [petals, Vector2(1, 1)]]:
		var arrays := (part[0] as LowPoly).commit().surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var out: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var tone: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var order: Variant = arrays[Mesh.ARRAY_INDEX]
		for i in (order.size() if order else at.size()):
			var v: int = order[i] if order else i
			st.set_color(tone[v])
			st.set_normal(out[v])
			st.set_uv2(part[1])
			st.add_vertex(at[v])
	_made[key] = st.commit()
	return _made[key]


## As each is seen from across the valley: a few faces of the same colours and size. One sees all of Endins from
## anywhere in it, so its fields are never put away (LL-157).
static func distant(kind: String) -> Mesh:
	var key := "distant_" + kind
	if _made.has(key):
		return _made[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := func(a: Vector3, b: Vector3, c: Vector3, tone: Color, part := Vector2.ZERO) -> void:
		for at: Vector3 in [a, b, c]:
			st.set_color(tone)
			st.set_normal(Vector3(0, 0.6, 0.8))
			st.set_uv2(part)
			st.add_vertex(at)
	match kind:
		"sunflower":
			var green := Color(0.23, 0.4, 0.13)
			face.call(Vector3(-0.09, 0, 0), Vector3(0.09, 0, 0), Vector3(0, 3.4, 0.05), green)
			face.call(Vector3(-0.5, 2.0, 0), Vector3(0.5, 1.7, 0.2), Vector3(0, 0.9, 0), green.lightened(0.05))
			var c := Vector3(0, 0.34, 0.4)
			for turn: float in [0.0, PI]: # two triangles over one another: a flower of six petals
				var at := []
				for k in 3:
					var a := turn + TAU * k / 3.0
					at.append(c + Vector3(sin(a), cos(a), 0) * 1.12 + Vector3(0, 0, turn * 0.01))
				face.call(at[0], at[1], at[2], Color(1.0, 0.76, 0.12), Vector2(1, 1))
			var heart := []
			for k in 3:
				heart.append(c + Vector3(sin(TAU * k / 3.0), cos(TAU * k / 3.0), 0) * 0.55 + Vector3(0, 0, 0.1))
			face.call(heart[0], heart[1], heart[2], Color(0.25, 0.14, 0.06), Vector2(1, 0))
		"lavender":
			face.call(Vector3(-0.46, 0.0, 0.1), Vector3(0.46, 0.0, 0.1), Vector3(0, 0.55, 0), Color(0.32, 0.4, 0.29))
			face.call(Vector3(-0.55, 0.8, 0), Vector3(0.0, 0.2, 0.12), Vector3(0.55, 0.85, 0), Color(0.53, 0.38, 0.84))
			face.call(Vector3(0, 0.82, -0.5), Vector3(0.05, 0.2, 0), Vector3(0, 0.86, 0.5), Color(0.5, 0.34, 0.8))
		"rice":
			face.call(Vector3(-0.2, 0.55, 0), Vector3(0, 0, 0), Vector3(0.2, 0.62, 0), Color(0.42, 0.61, 0.2))
	_made[key] = st.commit()
	return _made[key]


static func sunflower_look() -> ShaderMaterial:
	if not _made.has("sunflower_look"):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/sunflower.gdshader")
		_made["sunflower_look"] = m
	return _made["sunflower_look"]


static func sway_look() -> Material:
	return Crops.material(true)


static func lavender(full: bool) -> Mesh:
	var key := "lavender%s" % full
	if _made.has(key):
		return _made[key]
	var l := LowPoly.new()
	l.ovoid(Vector3(0, 0.16, 0), Vector3(0.44, 0.3, 0.44), Color(0.38, 0.46, 0.34), Color(0.24, 0.3, 0.2), 3, 6)
	var n := 15 if full else 6
	for k in n:
		var a := k * 2.39996
		var d := sqrt((k + 0.5) / n) * 0.44
		var foot := Vector3(cos(a) * d, 0.3 - d * 0.2, sin(a) * d)
		var top := foot * 1.35 + Vector3.UP * (0.42 + 0.12 * (k % 3))
		var side := Vector3(-sin(a), 0, cos(a)) * (0.05 if full else 0.11)
		var tone := Color(0.46, 0.3, 0.78).lerp(Color(0.62, 0.46, 0.9), (k % 4) / 3.0)
		l.gable(foot.lerp(top, 0.35) - side, foot.lerp(top, 0.35) + side, top, tone)
		if full:
			l.gable(foot.lerp(top, 0.55) + side * 1.4, foot.lerp(top, 0.55) - side * 1.4, top + Vector3.UP * 0.05, tone.lightened(0.1))
	_made[key] = l.commit()
	return _made[key]


static func rice() -> Mesh:
	if not _made.has("rice"):
		var l := LowPoly.new()
		for k in 7:
			var a := TAU * k / 7.0 + 0.3
			var off := Vector3(cos(a), 0, sin(a)) * 0.05
			var side := Vector3(-sin(a), 0, cos(a)) * 0.03
			l.gable(off - side, off + side, off * 4.4 + Vector3.UP * (0.5 + 0.12 * (k % 3)), Color(0.3, 0.56, 0.16).lerp(Color(0.56, 0.66, 0.24), (k % 3) * 0.4))
		_made["rice"] = l.commit()
	return _made["rice"]
