class_name InnerSun
extends Node3D
## The sun of Endins and what hangs from it (docs/ENDINS.md): a splinter of the star in the middle of a hollow world, the
## eyelid of iron that turns round it, and all of that world that is out of reach: its fields, rivers, woods and
## towns, up the sides and overhead. Half of the land has day and half has night, and the line between goes round once
## in ROUND seconds. Every shader works out for itself which half a place is in (day_at in light_bake.gdshaderinc);
## here it is worked out for everything else. Whoever turns it says so with `turn_to`.

const ROUND := 240.0
const PACE := TAU / ROUND
enum { HALF = 1, SHUT, OPEN } # half of the land in the light; all of it in the dark; all of it in the light, for good
const EDGE := 0.32 # how wide dusk is: the sine of it, either side (DUSK in light_bake.gdshaderinc is the same): some 25 s of evening
const LID := 15.2
const GOLD := Color(0.86, 0.6, 0.22)
const DAY_AIR := Color(0.74, 0.74, 0.68)

static var _told := Vector4.ZERO # what the shaders were told last

var world: World
var bearing := 0.0 # the way the eyelid is open now, from +Z towards +X
var pace := PACE
var day := 1.0 # where whoever plays here stands
var lid: Node3D
var other: Node3D # the half that shuts it whole (the Lidkeeper)
var beams: Array[Dictionary] = [] # days of their own, called down (EndinsWar): at, reach
var how := HALF
var _noise := FastNoiseLite.new()
var _stood := Vector3.INF
var _light_day := -1.0


func _init(w: World) -> void:
	world = w
	name = "InnerSun"


func _ready() -> void:
	_noise.seed = 24
	_noise.frequency = 0.0085
	_noise.fractal_octaves = 3
	_land()
	_sun()
	turn_to(0.0, PACE)


func _exit_tree() -> void:
	_told = Vector4.ZERO
	SharedLook.set_now("eyelid", _told)


# --- Day and night --------------------------------------------------------------------------------------

## 1 by day, 0 by night, for a place and a way the eyelid is open (day_at, in the shaders).
static func day_for(at: Vector3, open_to: float) -> float:
	var out := (at - EndinsLand.SUN).normalized()
	return smoothstep(-EDGE, EDGE, out.x * sin(open_to) + out.z * cos(open_to))


func day_at(at: Vector3) -> float:
	for b in beams:
		if Vector2(at.x - (b["at"] as Vector3).x, at.z - (b["at"] as Vector3).z).length() < float(b["reach"]):
			return 1.0
	return 0.0 if how == SHUT else 1.0 if how == OPEN else day_for(at, bearing)


## Seconds until it is day there (less than nothing: it is), and seconds until it is night.
func until(at: Vector3) -> Vector2:
	var a := atan2(at.x, at.z)
	var off := fposmod(a - bearing + PI * 0.5, TAU) # 0 as the day reaches it from behind, PI as it leaves
	var turn := maxf(pace, 0.0001)
	if off < PI:
		return Vector2(-1.0, off / turn) if pace >= 0.0 else Vector2.ZERO
	return Vector2((off - PI) / turn, -1.0)


## The way it is open, and how fast it turns. The shaders turn it on by themselves from there, so they are told only
## when that changes.
func turn_to(open_to: float, how_fast: float) -> void:
	bearing = fposmod(open_to, TAU)
	pace = how_fast
	var shown := _told.x + _told.y * SharedLook.clock
	if is_equal_approx(_told.w, how) and is_equal_approx(_told.y, pace) and absf(angle_difference(shown, bearing)) < 0.012:
		return
	_told = Vector4(fposmod(bearing - pace * SharedLook.clock, TAU), pace, EndinsLand.SUN.y, how)
	SharedLook.set_now("eyelid", _told)


func be(what: int) -> void:
	if what != how:
		how = what
		turn_to(bearing, pace)


func _process(delta: float) -> void:
	lid.rotation.y = bearing
	# Shut whole, a second lid closes over the open side; open for good, the first goes over the back and stays there.
	other.visible = how == SHUT or other.scale.x > 0.3
	other.rotation.y = bearing + PI
	other.scale = other.scale.lerp(Vector3.ONE * (1.0 if how == SHUT else 0.2), minf(1.0, delta * 6.0))
	if how == OPEN:
		lid.rotation.x = lerpf(lid.rotation.x, 1.35, minf(1.0, delta * 0.7))
		lid.scale = lid.scale.lerp(Vector3.ONE * 1.12, minf(1.0, delta * 0.7))
	var eye := world._player_camera_position()
	var now := day_at(Vector3(eye.x, minf(eye.y, 40.0), eye.z))
	day = now
	# The light comes from where the sun hangs, for whoever looks.
	if eye.distance_squared_to(_stood) > 0.25:
		_stood = eye
		var from := (EndinsLand.SUN - eye).normalized() if eye.y < EndinsLand.SUN.y - 30.0 else Vector3(0.2, 1, 0.1).normalized()
		world.light_from(from)
	if absf(now - _light_day) > 0.01:
		_light_day = now
		world.inner_light(now)


# --- What is out of reach -------------------------------------------------------------------------------

## A place on the inside of the world: `th` from the middle of its floor (0) to overhead (PI), `ph` round it, `up` over
## its ground.
static func spot(th: float, ph: float, up := 0.0) -> Vector3:
	var r := EndinsLand.RADIUS + 1.0 - up
	return Vector3(sin(th) * sin(ph) * r, EndinsLand.RADIUS - cos(th) * r - EndinsLand.SINK, sin(th) * cos(ph) * r)


func _hill(th: float, ph: float) -> float:
	var n := _noise.get_noise_3dv(spot(th, ph))
	return (maxf(0.0, n) * 34.0 + maxf(0.0, n - 0.3) * 60.0) * smoothstep(0.62, 0.95, th)


func _water(th: float, ph: float, up: float) -> bool:
	var d := spot(th, ph)
	return up < 9.0 and (absf(_noise.get_noise_3dv(d * 0.4 + Vector3(300, 0, 0))) < 0.03 or _noise.get_noise_3dv(d * 0.8 + Vector3(0, 0, 900)) > 0.36)


func _tone(th: float, ph: float, up: float, cell: int) -> Color:
	var d := spot(th, ph)
	if up > 16.0:
		return Color(0.62, 0.55, 0.47).lerp(Color(0.9, 0.9, 0.88), smoothstep(22.0, 30.0, up))
	if _noise.get_noise_3dv(d * 1.4 + Vector3(0, 500, 0)) > 0.2:
		return Color(0.16, 0.29, 0.13).lerp(Color(0.24, 0.37, 0.15), fposmod(cell * 0.37, 1.0))
	return [Color(0.6, 0.5, 0.17), Color(0.33, 0.46, 0.14), Color(0.68, 0.54, 0.23), Color(0.27, 0.42, 0.14), Color(0.52, 0.32, 0.17), Color(0.42, 0.33, 0.5), Color(0.45, 0.52, 0.19), Color(0.3, 0.44, 0.15)][posmod(cell, 8)]


## One mesh of it all: the land in patches of field, its waters, towns with their windows, and woods.
func _land() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	const LAT := 46
	const LON := 108
	var from := asin((EndinsLand.EDGE + 5.0) / EndinsLand.RADIUS)
	var centre := Vector3(0, EndinsLand.RADIUS, 0)
	var at: Array = []
	for i in LAT + 1:
		var row: Array = []
		for j in LON:
			var th := lerpf(from, PI - 0.02, pow(float(i) / LAT, 1.12)) + (rng.randf_range(-0.007, 0.007) if i > 0 and i < LAT else 0.0)
			var ph := TAU * (j + (rng.randf_range(-0.14, 0.14) if i > 0 else 0.0)) / LON
			var up := _hill(th, ph)
			var p := spot(th, ph, up)
			if i == 0: # it begins under the wall at the end of the land
				p.y = EndinsLand.height(p.x * 0.985, p.z * 0.985, 0.0) - 2.0
			row.append([p, th, ph, up])
		at.append(row)
	for i in LAT:
		for j in LON:
			var q := [at[i][j], at[i][(j + 1) % LON], at[i + 1][j], at[i + 1][(j + 1) % LON]]
			var cell := hash(Vector2i(i / 2, j / 3)) >> 3
			for t: Array in [[0, 1, 2], [1, 3, 2]]:
				var a: Array = q[t[0]]
				var b: Array = q[t[1]]
				var c: Array = q[t[2]]
				var th: float = (a[1] + b[1] + c[1]) / 3.0
				var up: float = (a[3] + b[3] + c[3]) / 3.0
				var wet := _water(th, a[2], up)
				var col := Color(0.24, 0.46, 0.6) if wet else _tone(th, a[2], up, cell).lightened(rng.randf() * 0.06)
				_face(st, a[0], b[0], c[0], centre, Color(col, 0.5 if wet else 1.0))
	for k in 84:
		var th := acos(rng.randf_range(-0.98, 0.72))
		var ph := rng.randf() * TAU
		if _hill(th, ph) > 12.0 or _water(th, ph, 0.0):
			continue
		for h in rng.randi_range(5, 13):
			var th1 := th + rng.randfn(0.0, 0.028)
			var ph1 := ph + rng.randfn(0.0, 0.028) / maxf(0.3, sin(th))
			var foot := spot(th1, ph1, _hill(th1, ph1) - 1.0)
			var up := (centre - foot).normalized()
			var side := up.cross(Vector3(0.3, 0.2, 1.0)).normalized().rotated(up, rng.randf() * TAU)
			var s := rng.randf_range(3.4, 6.4)
			_house(st, foot, Basis(side, up, side.cross(up)), Vector3(s, s * rng.randf_range(0.8, 2.6 if h == 0 else 1.2) + 1.0, s * 1.25), h % 3)
	for k in 760:
		var th := acos(rng.randf_range(-0.99, 0.74))
		var ph := rng.randf() * TAU
		if _noise.get_noise_3dv(spot(th, ph) * 1.4 + Vector3(0, 500, 0)) < 0.16 or _hill(th, ph) > 17.0:
			continue
		var foot := spot(th, ph, _hill(th, ph) - 0.5)
		var up := (centre - foot).normalized()
		var s := rng.randf_range(4.0, 8.0)
		var side := up.cross(Vector3(0.3, 0.2, 1.0)).normalized()
		var green := Color(0.13, 0.25, 0.11).lightened(rng.randf() * 0.12)
		for f in 4:
			var a := side.rotated(up, TAU * f / 4.0) * s * 0.55
			var b := side.rotated(up, TAU * (f + 1) / 4.0) * s * 0.55
			_face(st, foot + a, foot + b, foot + up * s * 1.5, foot + a + b + up * 60.0, green.darkened(0.05 * (f % 2)), true)
	var mi := MeshInstance3D.new()
	mi.name = "Land"
	mi.mesh = st.commit()
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/inner_world.gdshader")
	mi.material_override = look
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A face turned towards `seen_from` (or away from the middle of a body that stands there).
static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, seen_from: Vector3, col: Color, _solid := false) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot(seen_from - a) < 0.0:
		n = -n
	st.set_color(col)
	st.set_normal(n)
	for p: Vector3 in [a, b, c]:
		st.add_vertex(p)


static func _house(st: SurfaceTool, foot: Vector3, turn: Basis, size: Vector3, kind: int) -> void:
	var wall := Color(0.93, 0.89, 0.8)
	var roof: Color = [Color(0.72, 0.36, 0.22), Color(0.64, 0.33, 0.2), Color(0.18, 0.4, 0.62)][kind]
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var ring: Array[Vector3] = [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var top := foot + turn * Vector3(0, size.y + size.x * 0.5, 0)
	for k in 4:
		var a := foot + turn * ring[k]
		var b := foot + turn * ring[(k + 1) % 4]
		var up := turn.y * size.y
		var out := foot + turn * ((ring[k] + ring[(k + 1) % 4]) * 6.0) + up * 0.5
		var shade := wall.darkened(0.06 * (k % 2))
		_face(st, a, b, b + up, out, shade)
		_face(st, a, b + up, a + up, out, shade)
		_face(st, a + up, b + up, top, out + turn.y * 20.0, roof.darkened(0.08 * (k % 2)))
		var mid := (a + b) * 0.5 + up * 0.55 + (out - (a + b) * 0.5).normalized() * 0.12
		var along := (b - a).normalized() * 0.9
		var high := turn.y * 1.0
		_face(st, mid - along - high, mid + along - high, mid + high, out, Color(1.0, 0.7, 0.32, 0.0))


## The sun, a splinter of the star with points of it standing out, and round it the eyelid: half a ball of dark plates,
## ribbed and riveted in brass, gold inside.
func _sun() -> void:
	var ball := LowPoly.new()
	ball.ovoid(Vector3.ZERO, Vector3.ONE * 9.0, Color(2.2, 1.8, 1.1), Color(2.0, 1.5, 0.8), 8, 14)
	for k in 9:
		var d := Vector3(sin(k * 2.4), cos(k * 1.7) * 0.8, cos(k * 2.4)).normalized()
		ball.prism(d * 7.0, d * 12.2, 2.4, 0.0, 5, Color(2.2, 1.7, 0.9))
	var mi := MeshInstance3D.new()
	mi.name = "Sun"
	mi.mesh = ball.commit()
	mi.material_override = MesenllaBuilder.glow_material()
	mi.position = EndinsLand.SUN
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * 110.0
	halo.mesh = disc
	var glow := ShaderMaterial.new()
	glow.shader = load("res://assets/shaders/inner_halo.gdshader")
	halo.material_override = glow
	halo.position = EndinsLand.SUN
	halo.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	lid = Node3D.new()
	lid.name = "Eyelid"
	lid.position = EndinsLand.SUN
	add_child(lid)
	var l := LowPoly.new()
	const N := 18
	const M := 10
	for i in M:
		for j in N:
			var p: Array[Vector3] = []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
				var th := PI * (i + o.x) / M
				var ph := PI * (j + o.y) / N
				p.append(Vector3(sin(th) * cos(ph), cos(th), -sin(th) * sin(ph)))
			var tone := Color(0.17, 0.17, 0.2).lerp(Color(0.27, 0.25, 0.24), fposmod((i * 7 + j * 5) * 0.23, 1.0))
			var r := LID + 0.4 * ((i + j) % 2)
			l._tri(p[0] * r, p[1] * r, p[2] * r, Vector3.ZERO, tone)
			l._tri(p[1] * r, p[3] * r, p[2] * r, Vector3.ZERO, tone)
			l._tri(p[0] * 14.6, p[1] * 14.6, p[2] * 14.6, (p[0] + p[3]) * 20.0, Color(1.1, 0.75, 0.3))
			l._tri(p[1] * 14.6, p[3] * 14.6, p[2] * 14.6, (p[0] + p[3]) * 20.0, Color(1.1, 0.75, 0.3))
			if (i + j) % 2 == 0 and i > 0 and i < M - 1: # a rivet at every other corner of its plates
				l.prism(p[0] * (r - 0.1), p[0] * (r + 0.55), 0.42, 0.22, 5, GOLD.darkened(0.2))
	for j in 7:
		var ph := PI * j / 6.0
		var way := Vector3(cos(ph), 0, -sin(ph))
		var pts: Array[Vector3] = []
		for i in 13:
			var th := PI * i / 12.0
			pts.append((way * sin(th) + Vector3.UP * cos(th)) * 15.9)
		for i in 12:
			var thick := 0.55 if j % 6 else 0.95
			l.prism(pts[i], pts[i + 1], thick, thick, 6, GOLD.darkened(0.12 * (i % 2)))
	# Its lashes, along both edges: by them one sees from the ground which way it is going.
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var th := PI * (i + 1.0) / 10.0
			var at := Vector3(side * sin(th), cos(th), 0)
			l.prism(at * 16.0, at * 20.5 + Vector3(0, 0, 3.4), 0.42, 0.05, 4, GOLD.lightened(0.1))
	for s: float in [-1.0, 1.0]: # its axle
		l.prism(Vector3(0, s * 14.0, 0), Vector3(0, s * 21.0, 0), 1.6, 1.0, 9, GOLD.darkened(0.15))
	var lm := MeshInstance3D.new()
	lm.name = "Plates"
	lm.mesh = l.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.09, 0.1)
	lm.material_override = mat
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lid.add_child(lm)
	other = lid.duplicate() as Node3D
	other.name = "OtherLid"
	other.scale = Vector3.ONE * 0.2
	other.visible = false
	add_child(other)
