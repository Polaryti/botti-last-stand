class_name CarpetSight
extends Node
## The squares of the grass carpet (FontaFlora.carpet) as the eye moves: each holds its tufts in the order in which they
## leave with distance, so only those still standing there are given to the graphics chip. A few squares a frame.

const THIN_FROM := 0.45 # the first tuft is gone at this part of the way, the last at all of it
const EACH := 120 # squares looked at in one frame

var vanish := 46.0
var _squares: Array[MultiMeshInstance3D] = []
var _reach := PackedFloat32Array() # from the middle of each to its corner
var _at := PackedVector3Array()
var _next := 0


func hold(node: MultiMeshInstance3D, reach: float) -> void:
	_squares.append(node)
	_reach.append(reach)
	_at.append(node.position)


## How many of `n` tufts still stand in a square whose nearest corner is `away`.
static func standing(n: int, away: float, vanish_at: float) -> int:
	return clampi(ceili(n * (1.0 - away / vanish_at) / (1.0 - THIN_FROM)), 0, n)


## The part of the way at which the tuft numbered k of n leaves.
static func part_of(k: int, n: int) -> float:
	return 1.0 - (1.0 - THIN_FROM) * k / n


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _squares.is_empty():
		return
	var eye := camera.global_position
	for i in mini(EACH, _squares.size()):
		_next = (_next + 1) % _squares.size()
		var away := eye.distance_to(_at[_next]) - _reach[_next] - 2.0 # (a little ahead of the walker)
		if away > vanish:
			continue # (not drawn at all: its own range)
		var mm := _squares[_next].multimesh
		var n := standing(mm.instance_count, away, vanish)
		if mm.visible_instance_count != n:
			mm.visible_instance_count = n
