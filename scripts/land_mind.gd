class_name LandMind
extends MesenllaMind
## What the minds of Times of Conquest's lands share (GelmarMind, AlhoraMind, RodamonMind, EndinsMind): walking a way
## of their own round what stands between, finding somebody to shoot at, and showing a blow before it falls.

const REROUTE := 1.4

var _route := PackedVector3Array()
var _route_i := 0
var _route_next := 0.0 # before when it does not ask again: with no way there, it used to ask every step
var _route_left := 0.0


## A step along the way to `goal`, round whatever stands between (PathGrid.route).
func _walk(z: Zombie, goal: Vector3, pace: float, delta: float, turn := 7.0) -> void:
	_route_left -= delta
	if (_route_left <= 0.0 or _route_i >= _route.size()) and z.world.now >= _route_next:
		_route_left = REROUTE
		_route_next = z.world.now + PathGrid.ASK_EVERY
		z.world.grid.ask(z.world.footing(z.position), goal, false, func(way: PackedVector3Array) -> void:
			_route = way
			_route_i = 0)
	while _route_i < _route.size() and Vector2(_route[_route_i].x - z.position.x, _route[_route_i].z - z.position.z).length() < 1.3:
		_route_i += 1
	var next := goal if _route_i >= _route.size() else _route[_route_i]
	_step(z, next, pace, delta, turn)


func _step(z: Zombie, next: Vector3, pace: float, delta: float, turn := 7.0) -> void:
	var d := Vector3(next.x - z.position.x, 0, next.z - z.position.z)
	var way := d.normalized() if d.length() > 0.08 else Vector3.ZERO
	var speed := minf(pace * (0.5 if z._slow > 0.0 else 1.0), d.length() / maxf(delta, 0.001))
	z.velocity = way * speed * z._tick_every
	z.move_and_slide()
	z.velocity /= maxf(1.0, z._tick_every)
	z.position.y = z.world.ground_at(z.position)
	if way != Vector3.ZERO:
		_face(z, z.position + way, delta, turn)


func _still(z: Zombie) -> void:
	z.velocity = Vector3.ZERO


## Whoever it can see best to shoot at: the nearest of them in reach with nothing between.
func _mark(z: Zombie, reach: float, high: float) -> Target:
	var best: Target = null
	var near := reach
	var eye := z.position + Vector3.UP * high
	for p: Target in z.world.players:
		if p.dead:
			continue
		var d := p.global_position.distance_to(z.position)
		if d < near and z.world.has_line_of_sight(eye, p.eye_position()):
			near = d
			best = p
	return best


## A blow it has shown, and what comes after it: true while it lasts.
func _busy(z: Zombie, delta: float, turn := 5.0, after := 0.7) -> bool:
	match phase:
		"tell":
			left -= delta
			_still(z)
			_face(z, aim, delta, turn)
			if left <= 0.0:
				if z._custom:
					_show(z, z._current_anim, false)
				z.mesenlla_warning = false
				phase = "after"
				left = after
			return true
		"after":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				if z._custom:
					_show(z, "")
			return true
	return false


func _tell(z: Zombie, at: Vector3, secs: float, pose: String) -> void:
	phase = "tell"
	left = secs
	aim = at
	if z._custom:
		_show(z, pose, true)
	else:
		z.mesenlla_warning = true
		z._current_anim = ""
		z._play(pose, 1.0 / maxf(secs, 0.4), 0.12)


static func _level(z: Zombie, target: Target, most := 2.6) -> bool:
	return absf(target.global_position.y - z.position.y) < most


static func _ahead(z: Zombie, far: float) -> Vector3:
	return z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * far
