class_name EndinsLife
extends Node3D
## What moves on Endins by itself (docs/ENDINS.md): wheels, sails, millstones, the wheels of the Winch, the mirrors, the
## boats, the hand of the sundial and the bell. EndinsWorks builds them and hands them over; here they are turned, those
## near enough to be seen moving, by the clock of the match, so that each is where it should be however seldom it is asked.
## (Water, smoke, cloth, birds and fireflies move in their shaders.) None of it is solid.
##
## Ways to move:
##   TURN    round its `axis`, `rate` radians a second.
##   LID     the same while the Eyelid turns: what turns it, or is turned by it. It stops when the Eyelid is held.
##   MIRROR  looks half way between the sun and the middle of the dark, so that it throws the one into the other; where it
##           is night itself, it hangs its head.
##   HAND    points where the day is, or where the night is (`rate` as an angle from it).
##   BOB     rocks as a boat does.
##   BELL    swings, and rings, as the day comes to it and as it goes.

enum { TURN, LID, MIRROR, HAND, BOB, BELL }
const SEEN := [70.0, 95.0, 130.0] # by Game.quality: metres from which it is worth turning
const RINGS_FOR := 9.0

var world: World
var parts: Array[Dictionary] = [] # node, how, axis, rate, base, from (where its turn begins)
var _t := 0.0
var _lid_t := 0.0 # seconds it has turned, at its usual pace
var _day := {} # bell -> whether it was day there
var _rung := {} # bell -> when it began


func _init(w: World) -> void:
	world = w
	name = "life"


func add(node: Node3D, how: int, axis := Vector3.BACK, rate := 0.5, from := 0.0) -> void:
	parts.append({"node": node, "how": how, "axis": axis, "rate": rate, "base": node.transform.basis, "from": from})


func _process(delta: float) -> void:
	var sun := world.inner_sun
	if sun == null:
		return
	_t += delta
	_lid_t += delta * sun.pace / InnerSun.PACE
	var eye := world._player_camera_position()
	var far: float = SEEN[clampi(Game.quality, 0, 2)]
	for p in parts:
		var node: Node3D = p["node"]
		var near := node.global_position.distance_squared_to(eye) < far * far
		if not near and p["how"] != HAND and p["how"] != BELL:
			continue
		match int(p["how"]):
			TURN: node.transform.basis = (p["base"] as Basis) * Basis(p["axis"], fmod(float(p["from"]) + _t * float(p["rate"]), TAU))
			LID: node.transform.basis = (p["base"] as Basis) * Basis(p["axis"], fmod(float(p["from"]) + _lid_t * float(p["rate"]), TAU))
			HAND: node.rotation.y = sun.bearing + float(p["rate"])
			BOB: node.transform.basis = (p["base"] as Basis) * Basis(Vector3.BACK, sin(_t * 1.1 + float(p["from"])) * float(p["rate"])) * Basis(Vector3.RIGHT, sin(_t * 0.73 + float(p["from"]) * 2.0) * float(p["rate"]) * 0.5)
			MIRROR: _aim(node, sun, delta)
			BELL: _swing(node, p, sun, near)


func _aim(node: Node3D, sun: InnerSun, delta: float) -> void:
	var at := node.global_position
	var dark := sun.bearing + PI
	var to_sun := (EndinsLand.SUN - at).normalized()
	var to_dark := (Vector3(sin(dark) * 80.0, 14.0, cos(dark) * 80.0) - at).normalized()
	var way := (to_sun + to_dark).normalized() * sun.day_at(at) + Vector3(to_dark.x, -1.2, to_dark.z) * (1.0 - sun.day_at(at))
	if way.length() < 0.05:
		return
	var want := Basis.looking_at(-way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT)
	node.global_basis = node.global_basis.orthonormalized().slerp(want, minf(1.0, delta * 0.8))


func _swing(node: Node3D, p: Dictionary, sun: InnerSun, near: bool) -> void:
	var day := sun.day_at(node.global_position) > 0.5
	if not _day.has(node):
		_day[node] = day
	elif day != _day[node]:
		_day[node] = day
		_rung[node] = _t
		p["next"] = 0.0
	var since := _t - float(_rung.get(node, -99.0))
	if since > RINGS_FOR + 5.0:
		return
	var strong := smoothstep(0.0, 1.2, since) * (1.0 - smoothstep(RINGS_FOR - 2.0, RINGS_FOR + 5.0, since))
	if near:
		node.transform.basis = (p["base"] as Basis) * Basis(p["axis"], sin(since * float(p["rate"])) * 0.85 * strong)
	if since < RINGS_FOR and since >= float(p.get("next", 0.0)):
		p["next"] = since + TAU / float(p["rate"])
		AstraBeam.hear(world, "toll_bell", node.global_position, -5.0)
