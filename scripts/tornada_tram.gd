class_name TornadaTram
extends Node3D
## Tornada's trams: a car to each outer and upper district, hung from the line that runs through it, going to and fro over
## people's heads while the Empire has the district and the trams run (TornadaWar.trams_run). Where each is comes from
## the clock of the match alone, so every phone has it in the same place. Nothing here can be touched: whoever wants to
## ride goes to the standard (TornadaWar.button).

const OUTER := 111.5 # how far out the line is, in the lower town
const UPPER := 66.0 # and in the upper
const LINE := 5.6 # over the ground
## How far each goes to either side of its square, along the line: where the wreck of the Lauds, the Works and the Academy
## stand in the way it stops short (tests/tornada_checks.gd runs a car's bulk along each).
const SPANS: Array[Vector2] = [Vector2(-18, 46), Vector2(-46, 46), Vector2(-7, 27), Vector2(-46, 46), Vector2(-46, 46), Vector2(-27, 7)]
const PACE := 4.4 # metres a second
const HALT := 5.0 # seconds at each end, and by the standard
const BLUE := Color(0.13, 0.24, 0.5)
const CREAM := Color(0.93, 0.88, 0.74)
const BRASS := Color(0.82, 0.58, 0.24)
const IRON := Color(0.2, 0.21, 0.26)

static var _meshes: Array[Mesh] = []

var world: World
var cars: Array[Node3D] = []


func _init(w: World) -> void:
	world = w
	name = &"Trams"


func _ready() -> void:
	for i in TornadaLand.RING:
		var car := make()
		car.visible = false
		add_child(car)
		cars.append(car)


## One of them, its line at its own height 0 and what hangs from it below; it goes along Z.
static func make() -> Node3D:
	if _meshes.is_empty():
		var l := LowPoly.new()
		var glow := LowPoly.new()
		_car(l, glow)
		_meshes = [l.commit(), glow.commit()]
	var car := Node3D.new()
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _meshes[k]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k == 1:
			mi.material_override = MesenllaModels.glow_material()
		car.add_child(mi)
	return car


static func _car(l: LowPoly, glow: LowPoly) -> void:
	const LONG := 5.2
	for z: float in [-1.5, 1.5]: # the wheels on the line, and the arms down to the roof
		l.prism(Vector3(-0.08, 0.1, z), Vector3(0.08, 0.1, z), 0.24, 0.24, 10, IRON)
		l.prism(Vector3(-0.11, 0.1, z), Vector3(0.11, 0.1, z), 0.1, 0.1, 8, BRASS)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.12, 0.1, z), Vector3(s * 0.5, -0.5, z), 0.045, 0.06, 5, IRON)
	l.box(Vector3(0, -0.56, 0), Vector3(1.2, 0.14, LONG - 0.7), CREAM.darkened(0.08)) # a roof of two steps
	l.box(Vector3(0, -0.7, 0), Vector3(1.9, 0.16, LONG + 0.2), CREAM)
	l.box(Vector3(0, -2.1, 0), Vector3(1.72, 0.74, LONG), BLUE)
	l.box(Vector3(0, -1.72, 0), Vector3(1.8, 0.08, LONG + 0.08), BRASS)
	l.box(Vector3(0, -2.36, 0), Vector3(1.78, 0.06, LONG + 0.06), BRASS)
	l.box(Vector3(0, -2.53, 0), Vector3(1.5, 0.14, LONG - 0.5), IRON)
	for s: float in [-1.0, 1.0]:
		for k in 6: # the posts between its windows
			l.box(Vector3(s * 0.83, -1.24, (k / 5.0 - 0.5) * (LONG - 0.14)), Vector3(0.09, 0.96, 0.14), BLUE.lightened(0.06))
		glow.box(Vector3(s * 0.77, -1.24, 0), Vector3(0.03, 0.8, LONG - 0.3), Color(1.0, 0.82, 0.5))
		for k in 3: # who is riding in it
			var at := Vector3(s * 0.8, -1.42, (k - 1) * 1.62 + s * 0.3)
			l.ovoid(at + Vector3.UP * 0.2, Vector3(0.03, 0.13, 0.11), Color(0.2, 0.13, 0.12), Color(0.2, 0.13, 0.12), 3, 7)
			l.ovoid(at + Vector3.DOWN * 0.12, Vector3(0.03, 0.24, 0.2), Color(0.17, 0.15, 0.22), Color(0.17, 0.15, 0.22), 3, 7)
		for q: float in [-1.0, 1.0]:
			glow.box(Vector3(q * 0.45, -1.24, s * (LONG * 0.5 - 0.03)), Vector3(0.62, 0.76, 0.03), Color(1.0, 0.82, 0.5))
		l.box(Vector3(0, -1.24, s * LONG * 0.5), Vector3(0.12, 0.9, 0.08), BLUE.lightened(0.06))
		glow.ovoid(Vector3(0, -2.05, s * (LONG * 0.5 + 0.05)), Vector3(0.17, 0.17, 0.08), Color(1.0, 0.94, 0.74), Color(1.0, 0.94, 0.74), 4, 9) # its lamp
		l.prism(Vector3(0, -2.05, s * (LONG * 0.5 - 0.02)), Vector3(0, -2.05, s * (LONG * 0.5 + 0.06)), 0.23, 0.21, 10, BRASS)
	for k in 8: # a star of the Navy's on its side
		for s: float in [-1.0, 1.0]:
			var a := TAU * k / 8.0
			l.prism(Vector3(s * 0.875, -2.05, 0), Vector3(s * 0.875, -2.05 + cos(a) * 0.24, sin(a) * 0.24), 0.045, 0.0, 4, BRASS)


## How far along its line a car is, -1 to 1, and how fast (metres a second, signed): out, a halt in the middle, on, a halt.
static func where(i: int, t: float, half: float) -> Vector2:
	var leg := half / PACE
	var round := 4.0 * (leg + HALT)
	var s := fposmod(t + i * 11.3, round)
	var part := int(s / (leg + HALT))
	var k := clampf(fmod(s, leg + HALT) / leg, 0.0, 1.0)
	var eased := smoothstep(0.0, 1.0, k)
	var fast := 6.0 * k * (1.0 - k) * PACE
	match part:
		0: return Vector2(-1.0 + eased, fast)
		1: return Vector2(eased, fast)
		2: return Vector2(1.0 - eased, -fast)
	return Vector2(-eased, -fast)


## Each step: `on` says which districts' cars are out.
func tick(t: float, on: Callable) -> void:
	for i in cars.size():
		var car := cars[i]
		car.visible = on.call(i)
		if not car.visible:
			continue
		var r := OUTER if TornadaLand.OUT[i] > TornadaLand.WALL else UPPER
		var span := SPANS[i]
		var half := (span.y - span.x) * 0.5
		var at := where(i, t, half)
		var a := TornadaLand.bearing(i) + (span.x + span.y + at.x * half * 2.0) * 0.5 / r
		var y := (TornadaLand.LOW if r > TornadaLand.WALL else TornadaLand.HIGH) + LINE
		var along := Vector3(cos(a), 0, -sin(a))
		car.transform = Transform3D(Basis.looking_at(along, Vector3.UP) * Basis(Vector3.BACK, sin(t * 1.7 + i) * 0.012 + at.y * 0.004) * Basis(Vector3.RIGHT, -at.y * 0.004), Vector3(sin(a) * r, y, cos(a) * r))
