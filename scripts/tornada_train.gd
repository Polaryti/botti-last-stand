class_name TornadaTrain
extends Node3D
## The hole in Tornada's sky, and what comes out of it when the city will not fall (docs/TORNADA.md): the Overture, the
## Ferrals' own fortress on rails, as long as a street. Where it is, is worked out from the clock of the match alone
## (place), so that every phone has it in the same place. TornadaWar says when it sets out and when it is sent back.

const CARS := ["engine", "tender", "boiler", "boiler", "boiler", "guns", "troops"]
const LENGTHS: Array[float] = [15.0, 8.6, 10.4, 10.4, 10.4, 11.0, 11.0]
const GAP := 0.8
const RUN := 17.0 # seconds from the hole to the platform
const HALT_V := -34.0 # where the engine's nose stops, along the Avenue
const BOILERS_AT := 1.0 # how far off the rails' middle a boiler hangs, towards the square
const COAL := Color(0.125, 0.12, 0.135)
const PLATE := Color(0.23, 0.22, 0.235)
const RUST := Color(0.38, 0.19, 0.1)
const BRASS := Color(0.78, 0.53, 0.2)
const BLOOD := Color(0.46, 0.07, 0.05)
const FIRE := Color(1.0, 0.46, 0.14)

var world: World
var hole: MeshInstance3D
var _frame: MeshInstance3D
var _look: ShaderMaterial
var cars: Array[Node3D] = []
var bodies: Array[StaticBody3D] = []
var open_ := 0.0
var wide := 0.0 # what it is on its way to
var s := -1.0 # how far along the rails its nose is, or below 0 while it has not come
var _was := -1.0
var _puffs: Array[MeshInstance3D] = []
var _puff_at := 0.0
var _wheels: Array[Node3D] = []
var _sea: ShaderMaterial


func _init(w: World) -> void:
	world = w
	name = "Overture"


func _ready() -> void:
	var at := TornadaLand.portal()
	hole = MeshInstance3D.new()
	hole.name = "Hole"
	var face := QuadMesh.new()
	face.size = Vector2.ONE * TornadaLand.PORTAL_R * 2.3
	hole.mesh = face
	_look = ShaderMaterial.new()
	_look.shader = load("res://assets/shaders/sky_tear.gdshader")
	_look.set_shader_parameter("clouds", load("res://assets/sprites/clouds.png"))
	hole.material_override = _look
	hole.transform = at
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hole)
	_frame = MeshInstance3D.new()
	_frame.name = "Frame"
	_frame.mesh = _ring_mesh()
	_frame.transform = at
	_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_frame)
	var way := MeshInstance3D.new()
	way.name = "Trestle"
	way.mesh = _trestle_mesh()
	way.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(way)
	for k in CARS.size():
		_build_car(k)
	open_ = wide
	_show_hole()


# --- Where it is ------------------------------------------------------------------------------------------------------------

## How far along the rails its nose stops.
static func halt() -> float:
	return TornadaLand.rail_long() - (62.0 + HALT_V)


static func length_to(k: int) -> float:
	var out := 0.0
	for n in k:
		out += LENGTHS[n] + GAP
	return out + LENGTHS[k] * 0.5


## The middle of a car once it stands: v along the Avenue.
static func standing_v(k: int) -> float:
	return HALT_V + length_to(k)


## `t`: seconds since it set out; `gone`: since it was sent back, or below 0.
func place(t: float, gone: float, delta: float) -> void:
	if t < 0.0:
		s = -1.0
	elif gone >= 0.0:
		s = halt() * (1.0 - ease(clampf(gone / (RUN * 0.8), 0.0, 1.0), 2.2))
	else:
		var k := clampf(t / RUN, 0.0, 1.0)
		s = halt() * (1.0 - pow(1.0 - k, 1.8))
	var still := t >= RUN and gone < 0.0
	for b in bodies:
		b.collision_layer = world._body.collision_layer if still else 0
	var fast := absf(s - _was) / maxf(delta, 0.001) if _was >= 0.0 else 0.0
	_was = s
	for k in cars.size():
		var at := s - length_to(k)
		cars[k].visible = s >= 0.0 and at > 4.0
		if cars[k].visible:
			cars[k].transform = TornadaLand.on_rail(at)
	for w in _wheels:
		w.rotate_object_local(Vector3.RIGHT, delta * fast / 0.75)
	_tick_smoke(delta, fast)


func running() -> bool:
	return s >= 0.0


## Whether a place is under its wheels just now.
func over(at: Vector3) -> bool:
	if s < 0.0:
		return false
	var uv := TornadaLand.within(TornadaLand.AVENUE, at.x, at.z)
	if absf(uv.x - TornadaLand.TRACK_U) > 2.1 or at.y > 4.0:
		return false
	var nose := HALT_V + (halt() - s)
	return uv.y > nose - 1.5 and uv.y < nose + length_to(CARS.size() - 1) + 6.0


func _process(delta: float) -> void:
	open_ = move_toward(open_, wide, delta * 0.5)
	_show_hole()
	_frame.rotate_object_local(Vector3.BACK, delta * 0.05)


func _show_hole() -> void:
	hole.visible = open_ > 0.01
	_frame.visible = open_ > 0.6
	_look.set_shader_parameter("open_", smoothstep(0.0, 1.0, open_))
	if _sea == null:
		var there := world.get_node_or_null("Sea") as MeshInstance3D
		_sea = there.material_override as ShaderMaterial if there != null else null
	if _sea != null:
		_sea.set_shader_parameter("open", smoothstep(0.0, 1.0, open_)) # its fire on the water


func _tick_smoke(delta: float, fast: float) -> void:
	_puff_at -= delta
	if s >= 0.0 and _puff_at <= 0.0 and cars[0].visible:
		_puff_at = 0.28 if fast > 1.0 else 0.8
		if Game.quality > 0 or fast > 1.0:
			world.fx_dust(cars[0].global_transform * Vector3(0, 5.4, 4.6), 1.5)


# --- What it is made of -----------------------------------------------------------------------------------------------------

func _ring_mesh() -> Mesh:
	var l := LowPoly.new()
	var r := TornadaLand.PORTAL_R
	const N := 14
	for k in N:
		var a := TAU * k / N
		var d := Vector3(cos(a), sin(a), 0)
		var turn := Basis(Vector3.BACK, a)
		if k % 7 == 3:
			continue # (it was put together in a hurry)
		l.turned_box(d * r * 1.02, Vector3(5.2, r * TAU / N * 0.84, 5.0), PLATE, turn)
		l.turned_box(d * (r * 1.02 + 2.8), Vector3(1.4, r * TAU / N * 0.6, 3.4), RUST, turn)
		for q: float in [-1.0, 1.0]:
			l.turned_box(d * r * 1.02 + turn.y * q * r * TAU / N * 0.32 + Vector3(0, 0, 2.7), Vector3(3.4, 0.8, 0.7), BRASS, turn)
		l.prism(d * (r * 1.02 - 2.6), d * (r * 1.02 - 5.6), 1.0, 0.1, 5, FIRE.lightened(0.2))
	return l.commit()


## Rails and sleepers hung in the air on what there was: girders, chains, the masts of ships.
func _trestle_mesh() -> Mesh:
	var l := LowPoly.new()
	var long := TornadaLand.rail_long()
	var d := 20.0
	while d < long - 124.0:
		var here := TornadaLand.on_rail(d)
		var next := TornadaLand.on_rail(d + 4.0)
		for q: float in [-0.85, 0.85]:
			l.prism(here * Vector3(q, 0, 0), next * Vector3(q, 0, 0), 0.12, 0.12, 4, PLATE.lightened(0.2), 0)
		l.prism(here * Vector3(0, -0.5, 0), next * Vector3(0, -0.5, 0), 0.42, 0.42, 4, RUST, 0)
		for n in 2:
			var one := TornadaLand.on_rail(d + n * 2.0)
			l.turned_box(one * Vector3(0, -0.14, 0), Vector3(3.2, 0.2, 0.4), Color(0.22, 0.14, 0.09), one.basis)
		if int(d) % 16 == 4:
			var foot := here.origin
			var deep := maxf(4.0, foot.y + 14.0)
			for q: float in [-1.0, 1.0]:
				l.prism(here * Vector3(q * 1.0, -0.4, 0), Vector3(foot.x, foot.y - deep, foot.z) + here.basis.x * q * (1.4 + deep * 0.13), 0.3, 0.42, 5, PLATE)
				l.prism(here * Vector3(q * 1.0, -deep * 0.3, 0), here * Vector3(-q * (1.0 + deep * 0.05), -deep * 0.62, 0), 0.14, 0.14, 4, RUST)
		d += 4.0
	return l.commit()


func _build_car(k: int) -> void:
	var car := Node3D.new()
	car.name = "Car%d" % k
	add_child(car)
	cars.append(car)
	var long := LENGTHS[k]
	var l := LowPoly.built()
	match CARS[k]:
		"engine": _engine(l, long)
		"tender": _tender(l, long)
		"boiler": _boiler_car(l, long)
		"guns": _gun_car(l, long)
		"troops": _troop_car(l, long)
	var mi := MeshInstance3D.new()
	mi.mesh = l.commit()
	StaticBatch.wear(mi)
	car.add_child(mi)
	var glow := LowPoly.new()
	_fires(glow, k, long)
	var lit := MeshInstance3D.new()
	lit.mesh = glow.commit()
	lit.material_override = MesenllaModels.glow_material()
	lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(lit)
	# Its wheels.
	var n := 5 if k == 0 else 3
	for q in n:
		var axle := Node3D.new()
		axle.position = Vector3(0, 0.78, (float(q) / (n - 1) - 0.5) * (long - 3.4))
		car.add_child(axle)
		var w := LowPoly.new()
		for side: float in [-1.0, 1.0]:
			w.prism(Vector3(side * 0.95, 0, 0), Vector3(side * 1.15, 0, 0), 0.78, 0.78, 14, PLATE.lightened(0.08))
			w.prism(Vector3(side * 1.1, 0, 0), Vector3(side * 1.22, 0, 0), 0.6, 0.6, 14, COAL)
			for spoke in 6:
				var a := TAU * spoke / 6.0
				w.prism(Vector3(side * 1.2, 0, 0), Vector3(side * 1.2, sin(a) * 0.68, cos(a) * 0.68), 0.07, 0.07, 4, BRASS if k == 0 else RUST)
		var wheel := MeshInstance3D.new()
		wheel.mesh = w.commit()
		StaticBatch.wear(wheel)
		axle.add_child(wheel)
		_wheels.append(axle)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.collision_layer = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.4, 4.4, long + GAP)
	shape.shape = box
	shape.position.y = 2.2
	body.add_child(shape)
	car.add_child(body)
	bodies.append(body)


static func _rivets(l: LowPoly, from: Vector3, to: Vector3, count: int, out: Vector3) -> void:
	for k in count:
		var p := from.lerp(to, (k + 0.5) / count)
		l.box(p + out * 0.03, Vector3.ONE * 0.12, BRASS.darkened(0.3))


static func _bed(l: LowPoly, long: float) -> void:
	l.box(Vector3(0, 1.45, 0), Vector3(3.2, 0.5, long), COAL)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 1.55, 1.0, 0), Vector3(0.24, 1.0, long - 0.6), PLATE)
		_rivets(l, Vector3(s * 1.68, 1.25, -long * 0.45), Vector3(s * 1.68, 1.25, long * 0.45), int(long * 1.1), Vector3(s, 0, 0))
		for q: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.9, 1.2, q * long * 0.5), Vector3(s * 0.9, 1.2, q * (long * 0.5 + 0.45)), 0.24, 0.3, 8, PLATE.lightened(0.1))


## Its engine: a boiler under plates, a chimney like a tower, and for a face a rhinoceros's, with a horn to open gates.
static func _engine(l: LowPoly, long: float) -> void:
	_bed(l, long)
	var z0 := -long * 0.5
	l.prism(Vector3(0, 3.1, z0 + 4.6), Vector3(0, 3.1, long * 0.5 - 2.0), 1.55, 1.5, 14, PLATE)
	for k in 6:
		var z := z0 + 5.0 + k * 1.5
		l.prism(Vector3(0, 3.1, z), Vector3(0, 3.1, z + 0.24), 1.64, 1.64, 14, BRASS if k % 2 == 0 else COAL)
	for s: float in [-1.0, 1.0]: # plates over it, like a hide
		for k in 4:
			var z := z0 + 5.6 + k * 2.1
			l.turned_box(Vector3(s * 1.7, 3.6, z), Vector3(0.2, 2.6, 1.9), BLOOD if k % 2 else COAL, Basis(Vector3.BACK, s * -0.24))
			_rivets(l, Vector3(s * 1.9, 4.5, z - 0.8), Vector3(s * 1.9, 4.5, z + 0.8), 4, Vector3(s, 0, 0))
		l.prism(Vector3(s * 1.5, 1.7, z0 + 5.0), Vector3(s * 1.5, 1.7, long * 0.5 - 1.6), 0.2, 0.2, 6, BRASS)
	# The cab.
	l.box(Vector3(0, 3.5, z0 + 2.2), Vector3(3.5, 3.8, 4.0), COAL)
	l.box(Vector3(0, 5.6, z0 + 2.2), Vector3(4.0, 0.3, 4.8), RUST)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 1.78, 4.0, z0 + 2.4), Vector3(0.1, 1.2, 1.7), Color(0.05, 0.04, 0.05))
	# Chimneys: one great, two small; a dome; a bell taken from somebody's tower.
	l.prism(Vector3(0, 4.4, long * 0.5 - 3.6), Vector3(0, 7.4, long * 0.5 - 3.6), 0.62, 0.72, 10, COAL)
	l.prism(Vector3(0, 7.2, long * 0.5 - 3.6), Vector3(0, 7.9, long * 0.5 - 3.6), 1.1, 0.95, 10, BRASS)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 0.8, 4.2, 0.2), Vector3(s * 1.1, 6.4, 0.0), 0.26, 0.3, 8, RUST)
	l.ovoid(Vector3(0, 4.7, 1.8), Vector3(0.8, 0.8, 0.8), BRASS, BRASS.darkened(0.4), 5, 10)
	l.prism(Vector3(0, 5.0, -1.4), Vector3(0, 5.7, -1.4), 0.55, 0.3, 9, BRASS.lightened(0.1))
	# The face.
	var f := long * 0.5
	l.prism(Vector3(0, 3.0, f - 2.0), Vector3(0, 2.7, f - 0.2), 1.75, 1.3, 10, PLATE.lightened(0.05))
	l.prism(Vector3(0, 2.7, f - 0.2), Vector3(0, 2.1, f + 1.0), 1.3, 0.75, 9, PLATE)
	l.prism(Vector3(0, 2.7, f + 0.5), Vector3(0, 5.0, f + 1.7), 0.5, 0.03, 8, BRASS.lightened(0.15)) # the horn
	l.prism(Vector3(0, 3.5, f - 0.3), Vector3(0, 4.6, f + 0.1), 0.34, 0.03, 7, BRASS)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 1.0, 4.2, f - 1.4), Vector3(s * 1.7, 5.3, f - 1.6), 0.4, 0.06, 6, COAL) # ears
		l.box(Vector3(s * 0.9, 3.5, f - 0.25), Vector3(0.8, 0.3, 0.5), COAL, Vector3(0, 0, s * -20.0)) # a brow
		for k in 3:
			l.box(Vector3(s * (0.35 + k * 0.42), 0.95, f + 1.0 - k * 0.3), Vector3(0.4, 1.5, 0.3), RUST, Vector3(-24, s * 20.0, 0)) # what clears the way


static func _tender(l: LowPoly, long: float) -> void:
	_bed(l, long)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 1.5, 2.8, 0), Vector3(0.24, 2.4, long - 0.6), PLATE)
		_rivets(l, Vector3(s * 1.64, 3.7, -long * 0.42), Vector3(s * 1.64, 3.7, long * 0.42), 8, Vector3(s, 0, 0))
		l.box(Vector3(0, 2.8, s * (long * 0.5 - 0.4)), Vector3(3.2, 2.4, 0.24), PLATE)
	for k in 16:
		var a := k * 2.4
		l.ovoid(Vector3(sin(a) * 0.9, 3.7 + 0.3 * (k % 3), cos(a * 1.7) * long * 0.36), Vector3(0.65, 0.5, 0.65), COAL, Color(0.02, 0.02, 0.025), 3, 6)


## What feeds it: a wagon with a boiler hung out over its side, that the crew of the city can get at (the enemy "boiler").
static func _boiler_car(l: LowPoly, long: float) -> void:
	_bed(l, long)
	l.box(Vector3(0, 2.7, 0), Vector3(3.0, 2.2, long - 0.6), COAL)
	for k in 4:
		l.box(Vector3(0, 2.7, (k - 1.5) * long * 0.23), Vector3(3.2, 2.3, 0.3), RUST)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 0.8, 3.8, -long * 0.3), Vector3(s * 0.8, 3.8, long * 0.3), 0.36, 0.36, 8, BRASS.darkened(0.2))
	l.prism(Vector3(0, 3.7, long * 0.3), Vector3(0, 6.0, long * 0.3), 0.4, 0.5, 8, PLATE)
	l.prism(Vector3(0, 3.7, -long * 0.3), Vector3(0, 5.4, -long * 0.3), 0.3, 0.4, 8, PLATE)


static func _gun_car(l: LowPoly, long: float) -> void:
	_bed(l, long)
	l.box(Vector3(0, 2.4, 0), Vector3(3.3, 1.6, long - 0.4), PLATE)
	l.prism(Vector3(0, 3.2, 0), Vector3(0, 5.2, 0), 2.1, 1.6, 10, BLOOD)
	l.prism(Vector3(0, 5.2, 0), Vector3(0, 5.5, 0), 1.7, 1.2, 10, COAL)
	for s: float in [-0.55, 0.55]:
		l.prism(Vector3(s - 0.4, 4.4, 0.0), Vector3(s - 5.6, 6.6, 0.0), 0.34, 0.24, 9, COAL)
		l.prism(Vector3(s - 5.3, 6.46, 0.0), Vector3(s - 5.9, 6.72, 0.0), 0.4, 0.4, 9, BRASS)
	for q: float in [-1.0, 1.0]:
		for k in 5:
			l.prism(Vector3((k - 2) * 0.55, 3.2, q * long * 0.38), Vector3((k - 2) * 0.55, 4.1, q * long * 0.38), 0.2, 0.05, 7, BRASS)


static func _troop_car(l: LowPoly, long: float) -> void:
	_bed(l, long)
	l.box(Vector3(0, 3.2, 0), Vector3(3.3, 3.2, long - 0.5), BLOOD)
	l.box(Vector3(0, 4.95, 0), Vector3(3.7, 0.3, long), COAL)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			l.box(Vector3(s * 1.7, 2.9, (k - 1) * 3.2), Vector3(0.12, 2.3, 1.9), RUST)
			l.box(Vector3(s * 1.76, 3.5, (k - 1) * 3.2), Vector3(0.12, 0.24, 1.2), Color(0.04, 0.03, 0.03))
	for k in 5:
		l.prism(Vector3(0, 5.0, (k - 2) * 2.0), Vector3(0, 5.9, (k - 2) * 2.0), 0.1, 0.01, 4, BRASS)


static func _fires(l: LowPoly, k: int, long: float) -> void:
	match CARS[k]:
		"engine":
			var f := long * 0.5
			for s: float in [-1.0, 1.0]:
				l.ovoid(Vector3(s * 0.95, 3.2, f + 0.02), Vector3(0.24, 0.17, 0.2), Color(1.0, 0.8, 0.4), FIRE, 4, 7)
				l.box(Vector3(s * 1.84, 4.0, -long * 0.5 + 2.4), Vector3(0.05, 0.9, 1.3), FIRE.darkened(0.2))
			l.prism(Vector3(0, 7.85, f - 3.6), Vector3(0, 7.95, f - 3.6), 0.7, 0.7, 9, FIRE)
		"boiler":
			for q in 3:
				l.box(Vector3(-1.53, 2.0 + q * 0.5, long * 0.36), Vector3(0.05, 0.14, 1.0), FIRE)
				l.box(Vector3(1.53, 2.0 + q * 0.5, -long * 0.36), Vector3(0.05, 0.14, 1.0), FIRE)
		"troops":
			for s: float in [-1.0, 1.0]:
				for q in 3:
					l.box(Vector3(s * 1.83, 3.5, (q - 1) * 3.2), Vector3(0.03, 0.12, 1.0), FIRE)
		"tender", "guns":
			for s: float in [-1.0, 1.0]:
				l.ovoid(Vector3(s * 1.7, 1.9, long * 0.4), Vector3(0.14, 0.18, 0.18), FIRE.lightened(0.3), FIRE, 3, 6)
