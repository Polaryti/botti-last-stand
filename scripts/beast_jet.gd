class_name BeastJet
extends MultiMeshInstance3D
## A tongue of burning oil: what a Badger's torch and the throats of the great ones let out. Tufts of fire that go
## out along +Z, swell, and turn from white to smoke. One draw call; nothing is lit by it but itself.

const COUNT := 34
const LIFE := 0.55

var size := 1.0
var reach := 7.5
var _age := PackedFloat32Array()
var _way := PackedVector3Array()
var _next := 0.0
static var _ball: Mesh
static var _fire: StandardMaterial3D


func _init() -> void:
	if _ball == null:
		var s := QuadMesh.new()
		s.size = Vector2.ONE * 1.7
		_ball = s
		_fire = StandardMaterial3D.new()
		_fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fire.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fire.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_fire.vertex_color_use_as_albedo = true
		_fire.disable_receive_shadows = true
		_fire.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_fire.billboard_keep_scale = true
		var soft := GradientTexture2D.new()
		soft.width = 64
		soft.height = 64
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		soft.gradient = Gradient.new()
		soft.gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
		soft.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
		_fire.albedo_texture = soft
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _ball
	multimesh.instance_count = COUNT
	material_override = _fire
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-8, -4, -2), Vector3(16, 9, 22))
	set_meta("no_flash", true)
	top_level = true
	visible = false
	_age.resize(COUNT)
	_age.fill(9.0)
	_way.resize(COUNT)


func blow(on: bool, delta: float) -> void:
	if on:
		visible = true
		_next -= delta
		while _next <= 0.0:
			_next += LIFE / COUNT
			for i in COUNT:
				if _age[i] > LIFE:
					_age[i] = 0.0
					_way[i] = Vector3(randf_range(-0.17, 0.17), randf_range(-0.08, 0.07), 1.0)
					break
	elif not visible:
		return
	var any := false
	for i in COUNT:
		_age[i] += delta
		var k := _age[i] / LIFE
		if k >= 1.0:
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		any = true
		var far := (1.0 - (1.0 - k) * (1.0 - k)) * reach
		var fat := size * (0.12 + 1.15 * k) * (1.0 - smoothstep(0.75, 1.0, k) * 0.5)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * fat), _way[i] * Vector3(far, far, far) + Vector3(0, k * k * 0.7 * size, 0)))
		var c := Color(1.0, 0.85, 0.5).lerp(Color(1.0, 0.3, 0.05), smoothstep(0.0, 0.45, k)).lerp(Color(0.18, 0.03, 0.01), smoothstep(0.5, 1.0, k))
		c.a = 0.75 * (1.0 - smoothstep(0.55, 1.0, k))
		multimesh.set_instance_color(i, c)
	visible = any or on
