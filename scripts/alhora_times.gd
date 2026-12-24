class_name AlhoraTimes
extends Node3D
## Alhora's two times (docs/ALHORA.md), one standing at a time. As the map is built (MapAlhora) each time's
## buildings are gathered apart: their meshes under a node of their own, what is solid of them on a body of their
## own, the cells they close and the lamps they have. To turn from one to the other is then to show a node,
## to change which body can be touched, to flip those cells and to put on the other baked light.
##   stand   one time and not the other, at once
##   turn    one giving way to the other along a ring that spreads (what AlhoraNight calls)
##   warn    the outlines of what is about to be there
##   hand    in the palace's hall both at once, parted by a clock's hand (the Last Queen's last act)

const TURN := 1.5 # seconds a turn takes
const FAR := 150.0

var world: World
var sets: Array[Dictionary] = [{}, {}] # by time: {node, body, cells, lamps, light, plain, other}
var shown := AlhoraLand.NOW
var turning := -1.0 # how far through a turn, or below 0
var warned := 0.0
var _from := Vector3.ZERO
var _look: Array[ShaderMaterial] = []
var _ghost: ShaderMaterial
var _wheel: Node3D
var _hand := false


func _init(w: World) -> void:
	world = w
	name = "Times"


## Builds one time's own, and gathers it.
func part(b: MapBuilder, time: int, build: Callable) -> void:
	b.flush()
	var from := world.get_child_count()
	var lamps := world.lamps
	var body := world._body
	var astar := world.grid.astar
	world.lamps = []
	world._body = StaticBody3D.new()
	world._body.collision_layer = body.collision_layer
	world._body.collision_mask = body.collision_mask
	world.grid.astar = AStarGrid2D.new()
	world.grid.astar.region = astar.region
	world.grid.astar.update()
	build.call()
	b.flush()
	var cells: Array[Vector2i] = []
	for y in world.grid.size:
		for x in world.grid.size:
			if world.grid.astar.is_point_solid(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	var node := Node3D.new()
	node.name = "Now" if time == AlhoraLand.NOW else "Then"
	while world.get_child_count() > from:
		var n := world.get_child(from)
		world.remove_child(n)
		node.add_child(n)
	sets[time] = {"node": node, "body": world._body, "cells": cells, "lamps": world.lamps, "light": {}, "plain": [], "other": []}
	world.lamps = lamps
	world._body = body
	world.grid.astar = astar


## Once the map is whole (World.setup): each time merged, its light made ready, and the first one stood up.
func settle(file: String, tint: Vector3) -> void:
	_wheel = sets[AlhoraLand.THEN]["node"].get_node_or_null("Noria")
	for time in 2:
		var s := sets[time]
		var node: Node3D = s["node"]
		add_child(node)
		StaticBatch.run(world, 0, node)
		world._stand_in_baked_light(0, node)
		world.add_child(s["body"])
		var own: Array[Vector2i] = []
		for c: Vector2i in s["cells"]:
			if not world.grid.astar.is_point_solid(c):
				own.append(c)
		s["cells"] = own
		for g: Node in node.get_children():
			var mi := g as MeshInstance3D
			var plain := mi != null and mi.mesh and mi.mesh.get_surface_count() == 1 and mi.get_active_material(0) == StaticBatch.still()
			(s["plain"] if plain else s["other"]).append(g)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/turning.gdshader")
		mat.set_shader_parameter("grain", load("res://assets/sprites/wall_grain.png"))
		_look.append(mat)
	_ghost = ShaderMaterial.new()
	_ghost.shader = load("res://assets/shaders/time_ghost.gdshader")
	sets[AlhoraLand.NOW]["light"] = LightBake.prepare(file, world.terrain, tint, world.baked_dark)
	sets[AlhoraLand.THEN]["light"] = LightBake.prepare(file.replace(".tscn", "_then.tscn"), world.terrain, tint, world.baked_dark)
	stand(AlhoraLand.NOW)


## The solids and the cells of one time, and not the other's.
func _hold(time: int) -> void:
	for t in 2:
		(sets[t]["body"] as StaticBody3D).collision_layer = world._body.collision_layer if t == time else 0
		(sets[t]["body"] as StaticBody3D).collision_mask = world._body.collision_mask if t == time else 0
	world.grid.hold()
	for c: Vector2i in sets[1 - time]["cells"]:
		world.grid.shut(c, false)
	for c: Vector2i in sets[time]["cells"]:
		world.grid.shut(c, true)
	world.grid.let_go()


func _wear(time: int, mat: Material) -> void:
	for g: GeometryInstance3D in sets[time]["plain"]:
		g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mat else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _show_other(time: int, on: bool) -> void:
	for g: Node3D in sets[time]["other"]:
		g.visible = on


func stand(time: int) -> void:
	shown = time
	turning = -1.0
	warned = 0.0
	_hand = false
	_hold(time)
	for t in 2:
		_wear(t, null)
		_show_other(t, true)
		(sets[t]["node"] as Node3D).visible = t == time
	_put_light(time)


func _put_light(time: int) -> void:
	if not (sets[time]["light"] as Dictionary).is_empty():
		LightBake.wear(sets[time]["light"])


## The other time comes, spreading from a place. What is solid changes at once; what is seen, as the ring passes.
func turn(time: int, from: Vector3) -> void:
	if time == shown and turning < 0.0:
		return
	shown = time
	_from = from
	turning = 0.0
	warned = 0.0
	_hold(time)
	for t in 2:
		_look[t].set_shader_parameter("turn_at", Vector2(from.x, from.z))
		_look[t].set_shader_parameter("turn_hand", Vector2.ZERO)
		_look[t].set_shader_parameter("turn_side", 1.0 if t == time else -1.0)
		_look[t].set_shader_parameter("turn_reach", 0.0)
		_wear(t, _look[t])
		_show_other(t, t != time)
		(sets[t]["node"] as Node3D).visible = true


## `k` from 0 to 1: the outlines of the other time, over this one.
func warn(k: float) -> void:
	if turning >= 0.0 or _hand:
		return
	var other := 1 - shown
	if (k > 0.0) != (warned > 0.0):
		_wear(other, _ghost if k > 0.0 else null)
		_show_other(other, k <= 0.0)
		(sets[other]["node"] as Node3D).visible = k > 0.0
	warned = k
	if k > 0.0:
		_ghost.set_shader_parameter("shown", k)


## Both times in the palace's hall, parted along a hand that points where `angle` says; now, everywhere else.
func hand(angle: float) -> void:
	if not _hand:
		stand(AlhoraLand.NOW)
		_hand = true
		for t in 2:
			_look[t].set_shader_parameter("turn_at", Vector2(AlhoraLand.HALL_MID.x, AlhoraLand.HALL_MID.z))
			_look[t].set_shader_parameter("turn_reach", 26.0)
			_look[t].set_shader_parameter("turn_side", 1.0 if t == AlhoraLand.THEN else -1.0)
			_wear(t, _look[t])
			_show_other(t, t == AlhoraLand.NOW)
			(sets[t]["node"] as Node3D).visible = true
	for t in 2:
		_look[t].set_shader_parameter("turn_hand", Vector2(cos(angle), -sin(angle)))


func _process(delta: float) -> void:
	if _wheel and shown == AlhoraLand.THEN:
		_wheel.rotation.x += delta * 0.35
	if turning < 0.0:
		return
	var was := turning
	turning += delta / TURN
	var reach := pow(clampf(turning, 0.0, 1.0), 1.7) * FAR
	for t in 2:
		_look[t].set_shader_parameter("turn_reach", reach)
	if was < 0.4 and turning >= 0.4:
		_put_light(shown)
		_show_other(shown, true)
		_show_other(1 - shown, false)
	if turning >= 1.0:
		turning = -1.0
		for t in 2:
			_wear(t, null)
			_show_other(t, true)
			(sets[t]["node"] as Node3D).visible = t == shown


## Whether something of a time stands on this place that does not now.
func would_wall(time: int, at: Vector3) -> bool:
	return time != shown and world.grid.to_cell(at) in _cells_of(time)


func _cells_of(time: int) -> Dictionary:
	if not sets[time].has("index"):
		var index := {}
		for c: Vector2i in sets[time]["cells"]:
			index[c] = true
		sets[time]["index"] = index
	return sets[time]["index"]
