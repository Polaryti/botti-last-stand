class_name TornadaFaces
extends Node3D
## The two faces of each of Tornada's districts (docs/TORNADA.md): what is there while the Empire holds it, and what the
## Ferrals put up. Built apart with the map (MapTornada), like Alhora's two times (AlhoraTimes): each is a node to show,
## a body to touch, and cells nobody walks. When a district changes hands the one gives way to the other along a ring
## that spreads from its standard. The houses themselves are always there, and so is their baked light.

const OURS := 0
const THEIRS := 1
const TURN := 2.2 # seconds one takes to give way to the other
const FAR := 86.0

var world: World
var sets := {} # Vector2i(district, face) -> {node, body, cells, plain, other}
var shown := PackedInt32Array()
var _turning := PackedFloat32Array() # how far through a turn each is, or below 0
var _look: Array[ShaderMaterial] = []


func _init(w: World) -> void:
	world = w
	name = &"Faces"
	shown.resize(TornadaLand.COUNT)
	shown.fill(-1)
	_turning.resize(TornadaLand.COUNT)
	_turning.fill(-1.0)


## Builds one face of one district, and gathers it.
func part(b: MapBuilder, i: int, face: int, build: Callable) -> void:
	b.flush()
	var from := world.get_child_count()
	var body := world._body
	var astar := world.grid.astar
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
	node.name = "%s%d" % ["Ours" if face == OURS else "Theirs", i]
	while world.get_child_count() > from:
		var n := world.get_child(from)
		world.remove_child(n)
		node.add_child(n)
	sets[Vector2i(i, face)] = {"node": node, "body": world._body, "cells": cells, "plain": [], "other": []}
	world._body = body
	world.grid.astar = astar


## Once the map is whole (World.setup): each merged and put in the light of its place, and the Empire's stood up.
func settle() -> void:
	for face in 2:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/turning.gdshader")
		mat.set_shader_parameter("grain", load("res://assets/sprites/wall_grain.png"))
		_look.append(mat)
	for key: Vector2i in sets:
		var s: Dictionary = sets[key]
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
	for i in TornadaLand.COUNT:
		stand(i, OURS)


func _hold(i: int, face: int) -> void:
	for f in 2:
		var s: Dictionary = sets.get(Vector2i(i, f), {})
		if not s.is_empty():
			(s["body"] as StaticBody3D).collision_layer = world._body.collision_layer if f == face else 0
			(s["body"] as StaticBody3D).collision_mask = world._body.collision_mask if f == face else 0
	world.grid.hold()
	for f: int in [1 - face, face]:
		for c: Vector2i in (sets.get(Vector2i(i, f), {}) as Dictionary).get("cells", []):
			world.grid.shut(c, f == face)
	world.grid.let_go()


func _wear(i: int, face: int, mat: Material) -> void:
	for g: GeometryInstance3D in (sets.get(Vector2i(i, face), {}) as Dictionary).get("plain", []):
		g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mat else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _show(i: int, face: int, on: bool) -> void:
	var s: Dictionary = sets.get(Vector2i(i, face), {})
	if not s.is_empty():
		(s["node"] as Node3D).visible = on


func _show_other(i: int, face: int, on: bool) -> void:
	for g: Node3D in (sets.get(Vector2i(i, face), {}) as Dictionary).get("other", []):
		g.visible = on


## One face of a district and not the other, at once.
func stand(i: int, face: int) -> void:
	if shown[i] == face and _turning[i] < 0.0:
		return
	shown[i] = face
	_turning[i] = -1.0
	_hold(i, face)
	for f in 2:
		_wear(i, f, null)
		_show_other(i, f, true)
		_show(i, f, f == face)


## The other face comes, spreading from a place. One district at a time wears the look that does it: a second that
## changes meanwhile is simply changed.
func turn(i: int, face: int, from: Vector3) -> void:
	if shown[i] == face:
		return
	for other in _turning.size():
		if _turning[other] >= 0.0:
			stand(i, face)
			return
	shown[i] = face
	_turning[i] = 0.0
	_hold(i, face)
	for f in 2:
		_look[f].set_shader_parameter("turn_at", Vector2(from.x, from.z))
		_look[f].set_shader_parameter("turn_hand", Vector2.ZERO)
		_look[f].set_shader_parameter("turn_side", 1.0 if f == face else -1.0)
		_look[f].set_shader_parameter("turn_reach", 0.0)
		_wear(i, f, _look[f])
		_show_other(i, f, f != face)
		_show(i, f, true)


func _process(delta: float) -> void:
	for i in _turning.size():
		if _turning[i] < 0.0:
			continue
		var was := _turning[i]
		_turning[i] += delta / TURN
		var reach := pow(clampf(_turning[i], 0.0, 1.0), 1.6) * FAR
		for f in 2:
			_look[f].set_shader_parameter("turn_reach", reach)
		if was < 0.35 and _turning[i] >= 0.35:
			_show_other(i, shown[i], true)
			_show_other(i, 1 - shown[i], false)
		if _turning[i] >= 1.0:
			_turning[i] = -1.0
			for f in 2:
				_wear(i, f, null)
				_show_other(i, f, true)
				_show(i, f, f == shown[i])
