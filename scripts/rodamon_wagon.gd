class_name RodamonWagon
extends Node3D
## A land-ship of the Salt Road (docs/RODAMON.md): a tower on four great wheels under two sails, that runs alongside,
## and lets a bridge fall on the ledge for its crew. Thrown off, the bridge takes the wagon with it. RodamonWalk
## says where it is (`come`, 0 to 1) and what becomes of it; each phone draws its own.

const HAUL := 13.0 # seconds to come up
const BERTHS: Array[float] = [-19.0, -30.0, -19.0, -30.0] # along the beast: two on the left, two on the right
const DECK := RodamonLand.FLOOR + 2.4
const WOOD := Color(0.46, 0.38, 0.29)
const WOOD_DARK := Color(0.26, 0.2, 0.15)
const SAIL := Color(0.78, 0.73, 0.62)
const SAIL_RED := Color(0.62, 0.22, 0.15)
const IRON := Color(0.2, 0.21, 0.24)

var berth := 0
var come := 0.0
var crew := 0
var next := 0.0
var leaving := 0.0 # seconds since it went, or was thrown off
var _fallen := false
var _wheels: Array[Node3D] = []
var _bridge: Node3D
var _open := false

static var _mesh: Mesh
static var _wheel: Mesh


func _init(n: int) -> void:
	berth = n
	name = "Wagon%d" % n


func side() -> float:
	return -1.0 if berth < 2 else 1.0


func edge() -> Vector3: # where its bridge comes down on the ledge
	var z := BERTHS[berth]
	var x := RodamonLand.RIM.x * pow(1.0 - pow(absf(z) / RodamonLand.RIM.y, 2.6), 1.0 / 2.6)
	return Vector3(side() * (x - 1.6), RodamonLand.FLOOR, z)


func bridge_end() -> Vector3:
	return edge()


func boarding() -> bool:
	return come >= 1.0 and _open and leaving <= 0.0


## The way its crew comes over (RodamonWalk.line_at).
func way_over() -> Dictionary:
	var at := edge()
	return {"on": "way", "p": [Vector3(side() * 35.5, DECK, at.z), Vector3(side() * 33.2, DECK, at.z), at + Vector3(0, 0.1, 0)], "secs": 2.4, "anim": "Running_A", "berth": berth}


func _ready() -> void:
	if _mesh == null:
		_mesh = _build()
		_wheel = _build_wheel()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	for z: float in [-4.6, 4.6]:
		for x: float in [-3.6, 3.6]:
			var w := MeshInstance3D.new()
			w.mesh = _wheel
			w.position = Vector3(x, 3.0, z)
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(w)
			_wheels.append(w)
	_bridge = Node3D.new()
	_bridge.position = Vector3(-3.2, DECK - RodamonLand.GROUND, 0)
	add_child(_bridge)
	var l := LowPoly.new()
	var long := 35.0 - 3.2 - absf(edge().x) + 1.2
	for k in int(long / 0.8):
		l.box(Vector3(-0.4 - k * 0.8, 0, 0), Vector3(0.74, 0.14, 2.6), WOOD.lerp(WOOD_DARK, fposmod(k * 0.43, 1.0)))
	for z: float in [-1.1, 1.1]:
		l.box(Vector3(-long * 0.5, -0.16, z), Vector3(long, 0.24, 0.2), WOOD_DARK)
		l.prism(Vector3(-long, -0.1, z), Vector3(-long - 0.6, -0.7, z), 0.1, 0.02, 5, IRON)
	var b := MeshInstance3D.new()
	b.mesh = l.commit()
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bridge.add_child(b)
	_bridge.rotation.z = -1.5
	_stand(0.0)


func drop() -> void:
	if _open or not is_inside_tree():
		return
	_open = true
	var down := atan2(DECK - RodamonLand.FLOOR, 35.0 - 3.2 - absf(edge().x))
	create_tween().tween_property(_bridge, "rotation:z", down, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)


func topple() -> void:
	leaving = 0.001
	_fallen = true


func go() -> void:
	leaving = maxf(leaving, 0.001)
	if _bridge:
		create_tween().tween_property(_bridge, "rotation:z", -1.5, 0.9)


func _process(delta: float) -> void:
	if leaving > 0.0:
		leaving += delta
		if leaving > (4.2 if _fallen else 9.0):
			queue_free()
			return
	_stand(delta)


func _stand(delta: float) -> void:
	var walk := (get_parent() as RodamonWalk) if get_parent() is RodamonWalk else null
	var ground := RodamonLand.GROUND - (walk.beast.bob if walk else 0.0)
	var e := 1.0 - pow(1.0 - come, 2.2)
	var x := lerpf(66.0, 35.0 + 3.2, smoothstep(0.45, 1.0, come))
	var z := lerpf(150.0, BERTHS[berth], e)
	if leaving > 0.0 and not _fallen:
		x += leaving * leaving * 0.7
		z += leaving * leaving * 1.6
	if leaving > 0.0 and _fallen:
		z += leaving * RodamonBeast.speed() * 0.9
	var t := Time.get_ticks_msec() * 0.001
	position = Vector3(side() * x, ground, z)
	rotation = Vector3(sin(t * 2.3 + berth) * 0.008, 0.0 if side() > 0.0 else PI, sin(t * 1.7 + berth) * 0.012)
	if _fallen: # over it goes, away from the beast
		var k := clampf(leaving / 2.4, 0.0, 1.0)
		rotation.z -= k * k * 1.5
		position.y -= maxf(0.0, leaving - 2.4) * 4.0
	for w in _wheels:
		w.rotation.x -= delta * 2.2 * (1.0 if side() > 0.0 else -1.0)


## Its frame, from the ground up; its bridge side is -X.
static func _build() -> Mesh:
	var l := LowPoly.new()
	var top := DECK - RodamonLand.GROUND
	l.box(Vector3(0, 4.4, 0), Vector3(6.2, 1.0, 12.4), WOOD_DARK)
	for z: float in [-4.6, 4.6]:
		l.prism(Vector3(-3.8, 3.0, z), Vector3(3.8, 3.0, z), 0.34, 0.34, 7, IRON)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			l.prism(Vector3(x * 2.9, 4.6, z * 4.0), Vector3(x * 2.4, top, z * 2.7), 0.34, 0.26, 6, WOOD_DARK)
	for k in 4: # floors, and the hides nailed over its sides
		var y := 8.4 + k * 4.4
		if y > top - 1.0:
			break
		var w := lerpf(2.9, 2.4, y / top)
		var d := lerpf(4.0, 2.7, y / top)
		l.box(Vector3(0, y, 0), Vector3(w * 2.0 + 0.4, 0.26, d * 2.0 + 0.4), WOOD)
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(s * w, y + 2.0, 0), Vector3(0.14, 3.4, d * 1.5), WOOD.darkened(0.12 * (k % 2)))
			l.box(Vector3(s * (w + 0.1), y + 2.0, 0), Vector3(0.1, 2.2, 1.7), SAIL_RED if (k + int(s)) % 2 else SAIL.darkened(0.2))
			l.prism(Vector3(-w, y, s * d), Vector3(w, y + 4.2, s * d), 0.12, 0.12, 5, WOOD_DARK)
	l.box(Vector3(0, top - 0.12, 0), Vector3(6.2, 0.26, 6.6), WOOD)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(0, top + 0.6, s * 3.2), Vector3(6.2, 1.1, 0.16), WOOD_DARK)
	l.box(Vector3(3.0, top + 0.6, 0), Vector3(0.16, 1.1, 6.4), WOOD_DARK)
	# The mast and its two sails, bellied by the wind from behind.
	l.prism(Vector3(1.6, 4.6, 0), Vector3(1.6, top + 11.5, 0), 0.34, 0.16, 7, WOOD_DARK)
	for q: Array in [[top + 10.0, top + 3.6, 4.6, SAIL], [top - 2.0, top - 10.5, 6.4, SAIL_RED]]:
		var y0: float = q[0]
		var y1: float = q[1]
		var half: float = q[2]
		l.prism(Vector3(1.6 - half, y0, -0.4), Vector3(1.6 + half, y0, -0.4), 0.15, 0.15, 5, WOOD_DARK)
		for i in 4:
			for j in 3:
				var c := func(a: int, b: int) -> Vector3:
					var u := a / 4.0
					var v := b / 3.0
					return Vector3(1.6 + lerpf(-half, half, u) * (1.0 - 0.1 * v), lerpf(y0, y1, v), -0.5 - sin(u * PI) * sin(0.4 + v * 2.2) * 1.7)
				var tone: Color = (q[3] as Color).darkened(0.07 * ((i + j) % 2))
				l.gable(c.call(i, j), c.call(i + 1, j), c.call(i, j + 1), tone)
				l.gable(c.call(i + 1, j), c.call(i + 1, j + 1), c.call(i, j + 1), tone)
	l.gable(Vector3(1.6, top + 11.4, 0), Vector3(1.6, top + 10.2, 0), Vector3(1.6, top + 10.6, 3.4), SAIL_RED)
	return l.commit()


static func _build_wheel() -> Mesh:
	var l := LowPoly.new()
	for k in 14:
		var a := TAU * k / 14.0
		var c := TAU * (k + 1) / 14.0
		l.prism(Vector3(0, sin(a), cos(a)) * 2.85, Vector3(0, sin(c), cos(c)) * 2.85, 0.3, 0.3, 5, WOOD.darkened(0.1 * (k % 2)))
		l.prism(Vector3(0, sin(a), cos(a)) * 3.02, Vector3(0, sin(c), cos(c)) * 3.02, 0.2, 0.2, 4, IRON)
	for k in 7:
		var a := TAU * k / 7.0
		l.prism(Vector3.ZERO, Vector3(0, sin(a), cos(a)) * 2.8, 0.2, 0.14, 5, WOOD_DARK)
	l.prism(Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), 0.55, 0.55, 9, IRON)
	return l.commit()
