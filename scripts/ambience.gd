class_name Ambience
extends Node3D
## The air of the lands beyond the Mists, around whoever is looking: long wisps of mist drifting
## through the trees on the wind, motes of mist light hanging and wandering in the twilight, and in the
## Valleys of Mesenlla leaves coming down from the forest; at Mist Bastion fine mist sifting down and
## sparks of the Great Portal carried up on the wind; over the sea of Vael, low sea-mist and the deep's
## green light rising off the water; on Fontanova, fireflies blinking in the dark, petals and olive
## leaves blown off the trees, a star falling now and then, and a thin violet haze that is the god's. It follows the camera, so it costs the same
## wherever you are, and it is only drawn on this phone.

const WISPS := 9
const WISP_REACH := 30.0 # how far round the camera the wisps drift before they come round again
const WIND := Vector3(0.9, 0.0, 0.35)

var world: World
var _wisps: Array[MeshInstance3D] = []
var _turn := 0
var _motes: CPUParticles3D
var _falling: CPUParticles3D
var _storm: CPUParticles3D # a blizzard over Gelmar, a sandstorm over Alhora: only while `wild`
var wild := false
var _sea := false
var _isle := false
static var _wisp_material: ShaderMaterial


## Where it is drawn: the lands beyond the Mists (World adds it itself there), and the drowned
## kingdom of Vael, where it is the sea's: low banks of sea-mist on the water and the green light of
## the deep rising off it.
static func wanted(w: World) -> bool:
	return w.map_id in SpawnRules.VAEL or w.map_id == "fontanova"


func _init(w: World) -> void:
	world = w
	name = "Ambience"


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9157
	var quiet := Game.quality == 0
	_sea = world.map_id in SpawnRules.VAEL
	_isle = world.map_id == "fontanova"
	var astra := world.map_id == "astravale"
	for i in (WISPS / 2 if quiet else WISPS):
		var wisp := MeshInstance3D.new()
		wisp.mesh = _wisp_mesh(r.randf_range(7.0, 13.0), r.randf_range(0.8, 1.6), r)
		# Each wisp fades on its own, so each has its own copy of the look.
		wisp.material_override = _wisp_look().duplicate()
		wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wisp.set_meta("drift", r.randf_range(0.6, 1.3))
		wisp.set_meta("height", r.randf_range(0.5, 2.6) if _sea else r.randf_range(1.2, 6.0))
		if _sea:
			(wisp.material_override as ShaderMaterial).set_shader_parameter("mist", Vector3(0.66, 0.84, 0.84))
		elif _isle:
			(wisp.material_override as ShaderMaterial).set_shader_parameter("mist", Vector3(0.7, 0.6, 0.86))
		wisp.set_meta("phase", r.randf() * TAU)
		wisp.position = Vector3(r.randf_range(-WISP_REACH, WISP_REACH), 0, r.randf_range(-WISP_REACH, WISP_REACH))
		wisp.rotation.y = atan2(WIND.x, WIND.z) + r.randf_range(-0.4, 0.4)
		add_child(wisp)
		_wisps.append(wisp)
	var bastion := world.map_id == "bastion"
	_motes = _particles(0 if quiet else (60 if bastion else 80), Vector3(22, 4, 22), 0.14, 7.0)
	_motes.color = Color(0.55, 1.0, 0.95, 0.9) if not bastion else Color(1.0, 0.7, 0.4, 0.9)
	_motes.gravity = Vector3(0, 0.05 if not bastion else 0.35, 0)
	_motes.initial_velocity_min = 0.05
	_motes.initial_velocity_max = 0.3
	_motes.spread = 180.0
	add_child(_motes)
	if astra:
		# Astravale: gold dust off the broken star, going up as often as down.
		_motes.color = Color(1.0, 0.84, 0.55, 0.95)
		_motes.gravity = Vector3(0.05, 0.1, 0)
		_motes.amount = 34 if quiet else 110
		_motes.emitting = true
		_motes.emission_box_extents = Vector3(26, 7, 26)
		_falling = _particles(0, Vector3.ONE, 0.1, 1.0)
		for wisp in _wisps:
			(wisp.material_override as ShaderMaterial).set_shader_parameter("mist", Vector3(0.95, 0.75, 0.86))
			wisp.visible = false # (the cloud lies far below)
	elif _sea:
		# The light of the deep, rising off the water in slow green sparks; nothing falls.
		_motes.color = Color(0.4, 1.0, 0.8, 0.85)
		_motes.gravity = Vector3(0.05, 0.12, 0.02)
		_motes.amount = 30 if quiet else 90
		_motes.emitting = true
		_motes.emission_box_extents = Vector3(24, 2.5, 24)
		_falling = _particles(0, Vector3.ONE, 0.1, 1.0)
	elif _isle:
		# Fireflies wandering low over the grass, blinking.
		_motes.color = Color(0.85, 1.0, 0.35, 0.95)
		_motes.gravity = Vector3(0, 0.02, 0)
		_motes.amount = 40 if quiet else 130
		_motes.emitting = true
		_motes.emission_box_extents = Vector3(24, 1.8, 24)
		_motes.initial_velocity_max = 0.45
		_motes.lifetime = 4.0
		_motes.preprocess = 4.0
		_motes.color_ramp = _blinks()
		# Petals and olive leaves, blown off the trees along the wind.
		_falling = _particles(30 if quiet else 95, Vector3(22, 2, 22), 0.13, 9.0)
		_falling.color_ramp = null
		_falling.color_initial_ramp = _petal_colours()
		_falling.gravity = Vector3(0.6, -0.45, 0.2)
		_falling.angular_velocity_min = -200.0
		_falling.angular_velocity_max = 200.0
		_falling.angle_max = 360.0
	elif world.map_id == "gelmar":
		# Snow, falling slowly out of a clear sky; and a blizzard's, driven flat along the wind.
		_falling = _particles(60 if quiet else 190, Vector3(20, 4, 20), 0.11, 8.0)
		_falling.color = Color(0.92, 0.96, 1.0, 0.85)
		_falling.gravity = Vector3(0.12, -0.35, 0.06)
		_falling.initial_velocity_min = 0.2
		_falling.initial_velocity_max = 0.7
		_storm = _driven(Color(0.92, 0.97, 1.0, 0.75), 0.07, 0.75, quiet)
		for wisp in _wisps:
			(wisp.material_override as ShaderMaterial).set_shader_parameter("mist", Vector3(0.72, 0.85, 1.0))
	elif world.map_id == "alhora":
		# Dust hanging gold in the lamplight; and a sandstorm's, driven.
		_motes.color = Color(1.0, 0.8, 0.5, 0.8)
		_falling = _particles(30 if quiet else 90, Vector3(20, 3, 20), 0.05, 8.0)
		_falling.color = Color(1.0, 0.84, 0.6, 0.6)
		_falling.gravity = Vector3(0.5, -0.12, 0.2)
		_storm = _driven(Color(0.98, 0.78, 0.5, 0.6), 0.055, 0.6, quiet)
		for wisp in _wisps:
			(wisp.material_override as ShaderMaterial).set_shader_parameter("mist", Vector3(1.0, 0.8, 0.56))
	elif world.map_id == "endins":
		# Pollen gold in the day and fireflies in the dark (_process), and petals coming down from the orchards overhead.
		_motes.color_ramp = _blinks()
		_motes.gravity = Vector3(0.05, 0.03, 0)
		_motes.amount = 36 if quiet else 100
		_motes.emitting = true
		_motes.emission_box_extents = Vector3(24, 4, 24)
		_falling = _particles(16 if quiet else 46, Vector3(22, 3, 22), 0.1, 11.0)
		_falling.color_ramp = null
		_falling.color_initial_ramp = _petal_colours()
		_falling.gravity = Vector3(0.12, -0.32, 0.1)
		for wisp in _wisps:
			wisp.visible = false
	elif world.map_id == "tornada":
		# Embers up off the districts that burn, and their ash coming down over all of them.
		_motes.color_ramp = _blinks()
		_motes.color = Color(1.0, 0.62, 0.3, 0.9)
		_motes.gravity = Vector3(0.12, 0.22, 0.04)
		_motes.amount = 30 if quiet else 80
		_motes.emitting = true
		_motes.emission_box_extents = Vector3(24, 3, 24)
		_falling = _particles(20 if quiet else 64, Vector3(22, 4, 22), 0.055, 9.0)
		_falling.color = Color(0.62, 0.6, 0.66, 0.6)
		_falling.gravity = Vector3(0.16, -0.24, 0.08)
		for wisp in _wisps:
			wisp.visible = false
	elif world.map_id == "rodamon":
		# Fireflies and seeds over the grass it carries, streaming back past it as it walks; and the steppe's rain of dust.
		_motes.color = Color(1.0, 0.9, 0.6, 0.8)
		_falling = _particles(24 if quiet else 80, Vector3(22, 4, 22), 0.06, 7.0)
		_falling.color = Color(0.94, 0.95, 0.86, 0.6)
		_falling.gravity = Vector3(0.05, -0.06, 0.5)
		_falling.direction = Vector3(0, 0, 1)
		_falling.initial_velocity_min = 1.6
		_falling.initial_velocity_max = 3.4
		_storm = _driven(Color(0.72, 0.76, 0.86, 0.5), 0.05, 0.6, quiet)
		for wisp in _wisps:
			(wisp.material_override as ShaderMaterial).set_shader_parameter("mist", Vector3(0.74, 0.8, 0.94))
	elif bastion:
		# Fine mist sifting down on the mountaintop.
		_falling = _particles(40 if quiet else 110, Vector3(18, 2, 18), 0.09, 9.0)
		_falling.color = Color(0.85, 0.92, 1.0, 0.7)
		_falling.gravity = Vector3(0.3, -0.5, 0.1)
	else:
		# Leaves coming down out of the forest, turning as they fall.
		_falling = _particles(20 if quiet else 50, Vector3(18, 2, 18), 0.16, 10.0)
		_falling.color_ramp = null
		_falling.color_initial_ramp = _leaf_colours()
		_falling.gravity = Vector3(0.25, -0.6, 0.1)
		_falling.angular_velocity_min = -160.0
		_falling.angular_velocity_max = 160.0
		_falling.angle_max = 360.0
	_falling.position.y = 9.0
	add_child(_falling)


## A storm's grains: streaks along the wind, all round the eye, waiting until it is `wild`.
func _driven(col: Color, thick: float, long: float, quiet: bool) -> CPUParticles3D:
	var p := _particles(90 if quiet else 300, Vector3(17, 6, 17), thick, 1.6)
	var streak := QuadMesh.new()
	streak.size = Vector2(long, thick * 0.5)
	streak.material = (p.mesh as QuadMesh).material.duplicate()
	(streak.material as BaseMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	(streak.material as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	p.mesh = streak
	p.color = col
	p.direction = Vector3(1.0, -0.12, 0.38)
	p.spread = 5.0
	p.gravity = Vector3(3.0, -1.2, 1.0)
	p.initial_velocity_min = 13.0
	p.initial_velocity_max = 20.0
	p.rotation.y = 0.0
	p.particle_flag_align_y = false
	p.emitting = false
	add_child(p)
	return p


## Particles in a box round the camera that glow without light, coming and going softly.
func _particles(amount: int, extents: Vector3, size: float, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://assets/sprites/glow.png")
	m.disable_fog = true
	q.material = m
	p.mesh = q
	p.amount = maxi(1, amount)
	p.emitting = amount > 0
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3.UP
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color(1, 1, 1, 1))
	ramp.add_point(0.8, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## A firefly's light over its life: dark, a soft glow, dark, a brighter one, and out.
func _blinks() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	for p: Array in [[0.12, 0.0], [0.2, 0.9], [0.3, 0.05], [0.5, 0.0], [0.6, 1.0], [0.72, 0.1], [0.85, 0.0], [0.9, 0.7]]:
		g.add_point(p[0], Color(1, 1, 1, p[1]))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	return g


func _petal_colours() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(0.95, 0.92, 0.85))
	g.add_point(0.35, Color(0.92, 0.3, 0.25))
	g.add_point(0.6, Color(0.6, 0.64, 0.52))
	g.set_color(g.get_point_count() - 1, Color(0.95, 0.82, 0.3))
	return g


func _leaf_colours() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(0.42, 0.62, 0.28))
	g.add_point(0.5, Color(0.8, 0.55, 0.2))
	g.set_color(g.get_point_count() - 1, Color(0.62, 0.2, 0.15))
	return g


## Now and then a star falls over Fontanova: a bright streak across the sky, gone in a moment.
const SHOOTING_EVERY := 14.0 # seconds, on average
var _shooting: MeshInstance3D
var _shooting_left := 0.0
var _shooting_from := Vector3.ZERO
var _shooting_dir := Vector3.ZERO


func _shooting_star(delta: float, eye: Vector3) -> void:
	if _shooting == null:
		_shooting = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(9.0, 0.12)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = load("res://assets/sprites/glow.png")
		m.albedo_color = Color(1.0, 0.95, 0.85)
		m.disable_fog = true
		m.no_depth_test = false
		q.material = m
		_shooting.mesh = q
		_shooting.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shooting.visible = false
		add_child(_shooting)
	if _shooting_left > 0.0:
		_shooting_left -= delta
		var done := 1.0 - _shooting_left / 0.9
		var at := _shooting_from + _shooting_dir * done * 60.0
		_shooting.global_position = eye + at
		var m := (_shooting.mesh as QuadMesh).material as StandardMaterial3D
		m.albedo_color.a = sin(done * PI)
		_shooting.visible = _shooting_left > 0.0
		return
	if randf() < delta / SHOOTING_EVERY:
		var a := randf() * TAU
		_shooting_from = Vector3(cos(a) * 110.0, randf_range(70.0, 110.0), sin(a) * 110.0)
		_shooting_dir = (Vector3(-sin(a), -0.35, cos(a)) * (1.0 if randf() < 0.5 else -1.0)).normalized()
		_shooting_left = 0.9
		_shooting.global_position = eye + _shooting_from
		# Lie along its path, facing the eye.
		var side := _shooting_dir
		var face := (-_shooting_from).normalized()
		var up := face.cross(side).normalized()
		_shooting.global_basis = Basis(side, up, side.cross(up).normalized())
		_shooting.visible = true


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	if _isle and Game.quality > 0:
		_shooting_star(delta, eye)
	_motes.global_position = eye
	if _sea and world.tide:
		_motes.global_position.y = maxf(world.ground_at(eye), world.tide.level) + 1.6
	_falling.global_position = eye + Vector3.UP * 7.0
	if world.inner_sun:
		_motes.color = Color(0.5, 0.72, 1.0, 0.95).lerp(Color(1.0, 0.86, 0.5, 0.9), world.day_here)
		_falling.color = Color(0.3, 0.36, 0.6, 0.8).lerp(Color.WHITE, world.day_here)
	if _storm:
		_storm.global_position = eye + Vector3(-9.0, 1.5, -3.5)
		if _storm.emitting != wild:
			_storm.emitting = wild
	var t := world.now
	_turn += 1
	for i in range(_turn % 2, _wisps.size(), 2): # (each every other frame: they drift a hand's breadth a second)
		var wisp := _wisps[i]
		var drift: float = wisp.get_meta("drift")
		wisp.global_position += WIND * drift * delta * 2.0
		# Round again on the far side when it has drifted out of reach.
		var off := wisp.global_position - eye
		if absf(off.x) > WISP_REACH:
			wisp.global_position.x = eye.x - signf(off.x) * WISP_REACH * 0.95
		if absf(off.z) > WISP_REACH:
			wisp.global_position.z = eye.z - signf(off.z) * WISP_REACH * 0.95
		var ground := world.ground_at(wisp.global_position)
		if _sea and world.tide:
			ground = maxf(ground, world.tide.level) # on the water, not the seabed under it
		wisp.global_position.y = ground + float(wisp.get_meta("height")) + sin(t * 0.3 + float(wisp.get_meta("phase"))) * 0.6
		# Thin near the eye, so one never fills the screen, and fading at the edge of its reach.
		var flat := Vector2(off.x, off.z).length()
		var fade := clampf((flat - 3.0) / 6.0, 0.0, 1.0) * clampf((WISP_REACH - flat) / 6.0, 0.0, 1.0)
		(wisp.material_override as ShaderMaterial).set_shader_parameter("fade", fade)


## A long, twisting ribbon of mist, along Z.
func _wisp_mesh(length: float, width: float, r: RandomNumberGenerator) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 12
	var twist := r.randf_range(-1.2, 1.2)
	var bend := r.randf_range(-1.5, 1.5)
	var rows: Array = []
	for k in steps + 1:
		var t := float(k) / steps
		var z := (t - 0.5) * length
		var a := t * twist
		var across := Vector3(cos(a), sin(a) * 0.6, 0) * width * (0.35 + sin(t * PI) * 0.65)
		var mid := Vector3(sin(t * PI * 1.3) * bend, sin(t * PI * 2.0) * 0.4, z)
		rows.append([mid - across, mid + across, t])
	for k in steps:
		var a: Array = rows[k]
		var b: Array = rows[k + 1]
		for v: Array in [[a[0], 0.0, a[2]], [a[1], 1.0, a[2]], [b[1], 1.0, b[2]], [a[0], 0.0, a[2]], [b[1], 1.0, b[2]], [b[0], 0.0, b[2]]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
	return st.commit()


static func _wisp_look() -> ShaderMaterial:
	if _wisp_material:
		return _wisp_material
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
uniform float fade = 1.0;
uniform vec3 mist = vec3(0.86, 0.84, 1.0);
void fragment() {
	// Soft across the ribbon and at both ends, with a slow ripple running along it.
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float along = sin(UV.y * 3.14159);
	float ripple = 0.75 + 0.25 * sin(UV.y * 18.0 - TIME * 0.8 + UV.x * 3.0);
	ALBEDO = mist;
	ALPHA = smoothstep(0.0, 0.8, across) * along * ripple * 0.22 * fade;
}
"""
	_wisp_material = ShaderMaterial.new()
	_wisp_material.shader = sh
	return _wisp_material
