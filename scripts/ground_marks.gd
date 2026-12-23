class_name GroundMarks
extends Node3D
## The soot a blast leaves on the ground, bent over whatever lies there: Godot 4.8 gave the phones' renderer its
## decals (DEC-053). A few, used again and again. Only the land and what is built on it takes them (LAYERS): each
## shader they fall on is compiled a second time, so they never touch bodies, and `warm_up` has them ready before the
## night. On Low there are none.

const LAYERS := 4 | 32 # the land (MapBuilder._ground_mesh) and buildings (World._stand_in_baked_light)
const MARKS := 8 # what one stretch of ground can show at once is 8 too
const STAYS := 22.0 # seconds
const FADES := 6.0
const SOOT := Color(0.045, 0.04, 0.045, 0.88)
const NEAR := 2.6 # metres over the ground at which a blast still marks it

var world: World
var _marks: Array[Decal] = []
var _left: Array[float] = []


func _init(w: World) -> void:
	world = w
	name = "GroundMarks"
	for i in MARKS:
		var d := Decal.new()
		d.texture_albedo = load("res://assets/sprites/scorch.png")
		d.modulate = SOOT
		d.cull_mask = LAYERS
		d.upper_fade = 0.5
		d.lower_fade = 0.5
		d.distance_fade_enabled = true
		d.distance_fade_begin = 38.0
		d.distance_fade_length = 10.0
		d.visible = false
		add_child(d)
		_marks.append(d)
		_left.append(0.0)
	set_process(false)


## Whether a blast of this colour burns: orange and red do, magic does not.
static func burns(col: Color) -> bool:
	return col.r >= 0.9 and col.b <= 0.42 and col.g <= 0.78 and col.a >= 0.5


func lay(at: Vector3, radius: float) -> void:
	if Game.quality == 0:
		return
	var land := world.ground_at(at)
	if at.y - land > NEAR or radius < 1.0:
		return
	var wide := clampf(radius * 1.7, 2.4, 7.0)
	var here := Vector3(at.x, land, at.z)
	# One on top of another is one that lasts longer; otherwise the oldest makes room.
	var pick := 0
	for i in MARKS:
		if _left[i] > 0.0 and _marks[i].position.distance_to(here) < wide * 0.3:
			pick = i
			wide = maxf(wide, _marks[i].size.x)
			break
		if _left[i] < _left[pick]:
			pick = i
	var d := _marks[pick]
	if _left[pick] <= 0.0 or d.position.distance_to(here) >= wide * 0.3:
		d.position = here
		d.rotation.y = randf() * TAU
	d.size = Vector3(wide, maxf(2.4, wide * 0.6), wide)
	d.modulate.a = SOOT.a
	d.visible = true
	_left[pick] = STAYS
	set_process(true)


func _process(delta: float) -> void:
	var any := false
	for i in MARKS:
		if _left[i] <= 0.0:
			continue
		_left[i] -= delta
		if _left[i] <= 0.0:
			_marks[i].visible = false
			continue
		any = true
		if _left[i] < FADES:
			_marks[i].modulate.a = SOOT.a * _left[i] / FADES
	set_process(any)


func clear() -> void:
	for i in MARKS:
		_left[i] = 0.0
		_marks[i].visible = false


## All of them over everything in sight, for one picture: what they fall on is compiled now, not at the first blast.
func warm(at: Vector3) -> void:
	if Game.quality == 0:
		return
	var d := _marks[0]
	d.position = at
	d.size = Vector3(120, 60, 120)
	d.modulate.a = 0.01
	d.visible = true
