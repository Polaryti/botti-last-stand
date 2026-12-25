class_name IsleSea
extends Node3D
## The sea round an island of the archipelago (Fontanova): clear and blue-green in the shallows,
## dark far out, lapping white on the beaches, and out to the horizon on every side.
## It does not come and go like Port Vael's tide. Wading slows you, down to SLOW chest-deep; out past
## Terrain.ISLE_DROWN deep the water closes over your head, and after GRACE seconds there you start
## to drown (DROWN health a second) until you get back to where you can stand (Player).

const SLOW := 0.55
const SLOW_DEPTH := 1.2
const GRACE := 2.5
const DROWN := 12.0
const CELL := 2.0

var world: World
var level := Terrain.ISLE_SEA_Y
var _mat: ShaderMaterial
var _water: MeshInstance3D


func _init(owner_world: World) -> void:
	world = owner_world
	name = "IsleSea"


func _ready() -> void:
	_build_water()


## How deep the sea is here (0 on dry land).
## Measured from whichever is higher, the ground or `at` itself: someone up on a bridge over the
## Ravine, or on a jetty, stands above the water, however deep it is below (like MistTide.depth_at).
func depth_at(at: Vector3) -> float:
	return maxf(0.0, level - maxf(world.terrain.ground_height(at.x, at.z), at.y - 0.1))


## Over your head: you cannot stand here, and the sea will drown you.
func too_deep(at: Vector3) -> bool:
	return depth_at(at) > Terrain.ISLE_DROWN


## How much the water slows you here: 1 on dry land, down to SLOW chest-deep.
func slow_at(at: Vector3) -> float:
	var d := depth_at(at)
	if d <= 0.1:
		return 1.0
	return lerpf(1.0, SLOW, clampf(d / SLOW_DEPTH, 0.0, 1.0))


## The sea rising and falling (Fontanova's rising tide, FontaRites): the water is laid over all the
## ground the highest tide can reach, and the shader keeps it to the level.
func set_level(y: float) -> void:
	if is_equal_approx(y, level):
		return
	level = y
	if _mat:
		_mat.set_shader_parameter("level", level)


## The sea brightens with the dawn.
func set_dawn(k: float) -> void:
	if _mat:
		_mat.set_shader_parameter("dawn", k)


func _build_water() -> void:
	var t := world.terrain
	var half := float(t.half_extent)
	# Beyond the terrain, four large rectangles carry the sea to the horizon.
	var far := 900.0
	var horizon: Array[Rect2] = [
		Rect2(-far, -far, far * 2.0, far - half),
		Rect2(-far, half, far * 2.0, far - half),
		Rect2(-far, -half, far - half, 2.0 * half),
		Rect2(half, -half, far - half, 2.0 * half),
	]
	var mesh := WaterMesh.build(t, CELL, Terrain.ISLE_SEA_Y, Terrain.ISLE_SEA_Y + FontaRites.TIDE_RISE, horizon)
	if mesh == null:
		return
	_water = MeshInstance3D.new()
	_water.name = "IsleWater"
	_water.mesh = mesh
	_water.extra_cull_margin = 4.0
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://assets/shaders/tide_sea.gdshader")
	_mat.set_shader_parameter("clouds", World.CLOUDS)
	# The Mediterranean at night: deep blue far out, turquoise over the sand, little mist on it.
	_mat.set_shader_parameter("level", level)
	_mat.set_shader_parameter("deep", Vector3(0.02, 0.06, 0.13))
	_mat.set_shader_parameter("shallow", Vector3(0.1, 0.33, 0.36))
	_mat.set_shader_parameter("mist", Vector3(0.3, 0.42, 0.55))
	_mat.set_shader_parameter("foam", Vector3(0.85, 0.92, 0.95))
	if world.map_id == "selvaria":
		# A colder, greener sea under the forest's cliffs.
		_mat.set_shader_parameter("deep", Vector3(0.015, 0.05, 0.07))
		_mat.set_shader_parameter("shallow", Vector3(0.07, 0.22, 0.2))
		_mat.set_shader_parameter("mist", Vector3(0.28, 0.36, 0.38))
	if world.map_id == "thalys":
		_mat.set_shader_parameter("deep", Vector3(0.028, 0.15, 0.20))
		_mat.set_shader_parameter("shallow", Vector3(0.13, 0.48, 0.43))
		_mat.set_shader_parameter("mist", Vector3(0.5, 0.59, 0.57))
	_mat.set_shader_parameter("coastal", 1.0)
	_water.material_override = _mat
	add_child(_water)
