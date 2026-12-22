class_name SelvaNight
extends Node3D
## Selvaria's night (DEC-027, docs/SELVARIA.md "The rebuild"): dark under the canopy, moonlit in the open,
## so that hiding means something. Only drawn, never decided: every phone works out its own from where its
## camera is, and nothing here changes what anyone can do.
##   The dark follows where you stand: each part of the island is as dark under its trees as its "dark"
##     (SelvaFlora.ZONES), less so where the trees open out (OPEN_LIGHT), and the night's ambient light,
##     moonlight and fog (World.shade_*) ease towards it at EASE a second. Dawn lifts it.
##   Mist lies over the marsh, the gorge and the Yew Dark; fireflies drift over the marsh and the glades.

const SHADE_AMBIENT := 0.68 # of the night's ambient light left in the deepest dark
const SHADE_MOON := 0.72
const SHADE_FOG := 1.7 # times as thick
const SHADE_FOG_COLOUR := Color(0.035, 0.058, 0.068, 0.75)
const OPEN_LIGHT := 0.65 # how much of the dark lifts where no trees stand
const EASE := 0.45
const EYES_LIGHT := 0.9 # your own glow this much brighter in the deepest shade (Player.night_eyes)
const EYES_REACH := 0.35 # and this much further
const OPEN_CELL := 8.0
const OPEN_FULL := 1.6 # trees in an 8 m square (counting its neighbours, on average) that close the canopy
const MISTY := ["marsh", "gorge", "yewdark"]
const FIREFLY := ["marsh", "oakwood", "charcoal", "landing"]

var world: World
var shade := 0.0
var _open := PackedFloat32Array()
var _built := false
var _mist: CPUParticles3D
var _mist_material: ShaderMaterial
var _mist_now := 0.0
var _flies: CPUParticles3D
var _look := 0.0


func _init(w: World) -> void:
	world = w
	name = "SelvaNight"


## 0 by day, 1 at the dead of night (the sky's own measure, World._apply_sky).
func night() -> float:
	return 1.0 - smoothstep(0.25, 1.0, world._last_dawn)


## How open the canopy is here: 1 where no trees stand near, 0 under a closed canopy.
func open_at(x: float, z: float) -> float:
	if _open.is_empty():
		return 0.0
	var n := int(SelvaFlora.ZONE_REACH * 2.0 / OPEN_CELL)
	var i := clampi(int((x + SelvaFlora.ZONE_REACH) / OPEN_CELL), 0, n - 1)
	var j := clampi(int((z + SelvaFlora.ZONE_REACH) / OPEN_CELL), 0, n - 1)
	return _open[j * n + i]


## How dark the night is under the trees at this spot, by the dead of night: what the shade eases to.
func dark_here(at: Vector3) -> float:
	return SelvaFlora.dark_at(at.x, at.z) * (1.0 - OPEN_LIGHT * open_at(at.x, at.z))


func _build() -> void:
	_built = true
	var n := int(SelvaFlora.ZONE_REACH * 2.0 / OPEN_CELL)
	var count := PackedInt32Array()
	count.resize(n * n)
	for t: Vector3 in world.tree_spots:
		var i := int((t.x + SelvaFlora.ZONE_REACH) / OPEN_CELL)
		var j := int((t.z + SelvaFlora.ZONE_REACH) / OPEN_CELL)
		if i >= 0 and j >= 0 and i < n and j < n:
			count[j * n + i] += 1
	_open.resize(n * n)
	for j in n:
		for i in n:
			var sum := 0
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var a := clampi(i + di, 0, n - 1)
					var b := clampi(j + dj, 0, n - 1)
					sum += count[b * n + a]
			_open[j * n + i] = clampf(1.0 - sum / 9.0 / OPEN_FULL, 0.0, 1.0)
	_make_mist()
	_make_flies()


func _make_mist() -> void:
	_mist = CPUParticles3D.new()
	_mist.name = "LowMist"
	_mist.amount = 8 if Game.quality == 0 else 16
	_mist.lifetime = 9.0
	_mist.preprocess = 9.0
	_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_mist.emission_box_extents = Vector3(22, 0.6, 22)
	_mist.direction = Vector3(1, 0.0, 0.3)
	_mist.spread = 20.0
	_mist.initial_velocity_min = 0.2
	_mist.initial_velocity_max = 0.45
	_mist.gravity = Vector3.ZERO
	_mist.local_coords = false
	_mist.scale_amount_min = 0.9
	_mist.scale_amount_max = 1.7
	_mist.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 20, 80))
	var quad := QuadMesh.new()
	quad.size = Vector2(10, 1.8)
	_mist_material = MistAtmosphere.wisp_material(Vector3(0.46, 0.58, 0.6), 0.0)
	quad.material = _mist_material
	_mist.mesh = quad
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_mist.color_ramp = fade
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mist)


func _make_flies() -> void:
	_flies = CPUParticles3D.new()
	_flies.name = "Fireflies"
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.11
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://assets/sprites/glow.png")
	m.disable_fog = true
	q.material = m
	_flies.mesh = q
	_flies.amount = 30 if Game.quality == 0 else 90
	_flies.lifetime = 4.0
	_flies.preprocess = 4.0
	_flies.local_coords = false
	_flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flies.emission_box_extents = Vector3(22, 1.6, 22)
	_flies.direction = Vector3.UP
	_flies.spread = 180.0
	_flies.initial_velocity_min = 0.05
	_flies.initial_velocity_max = 0.4
	_flies.gravity = Vector3(0, 0.02, 0)
	_flies.color = Color(0.82, 1.0, 0.4, 0.95)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	for p: Array in [[0.12, 0.0], [0.2, 0.9], [0.3, 0.05], [0.5, 0.0], [0.6, 1.0], [0.72, 0.1], [0.85, 0.0], [0.9, 0.7]]:
		g.add_point(p[0], Color(1, 1, 1, p[1]))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	_flies.color_ramp = g
	_flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flies.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 20, 80))
	add_child(_flies)


func _process(delta: float) -> void:
	if not _built:
		if world.tree_spots.is_empty() or world.terrain == null:
			return
		_build()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	var dark := night()
	var target := dark * dark_here(at)
	shade = move_toward(shade, target, EASE * delta)
	world.shade_ambient = lerpf(1.0, SHADE_AMBIENT, shade)
	world.shade_moon = lerpf(1.0, SHADE_MOON, shade)
	world.shade_fog = lerpf(1.0, SHADE_FOG, shade)
	world.shade_fog_colour = Color(SHADE_FOG_COLOUR, SHADE_FOG_COLOUR.a * shade)
	world.apply_shade()
	var me := world.player
	if me and absf(me.night_eyes - shade) > 0.02:
		me.night_eyes = shade
		me._refresh_light()
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	var zone: String = SelvaFlora.zone_at(at.x, at.z)["name"]
	var ground := world.ground_at(at)
	_mist.global_position = Vector3(at.x, ground + 0.5, at.z)
	_mist_now = move_toward(_mist_now, (0.2 if zone in MISTY else 0.0) * dark, 0.05)
	_mist_material.set_shader_parameter("opacity", _mist_now)
	_mist.emitting = _mist_now > 0.005
	_flies.global_position = Vector3(at.x, ground + 1.2, at.z)
	_flies.emitting = dark > 0.5 and zone in FIREFLY
