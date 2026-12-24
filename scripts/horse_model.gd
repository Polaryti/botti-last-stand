class_name HorseModel
## One horse, shared by every rider: the knights', the Dread Rider's, and the one you see your own saddle on. Its legs,
## neck and tail move in the shader, so it costs a single draw call. Each rider has its own copy of the material,
## because each horse moves at its own pace. Its head is towards -Z.

const RIDDEN_SIZE := 0.82 # beside the game's big-headed people, a horse at full size swallows its rider
const SADDLE := 0.7 # how high a rider sits on a horse of that size, for someone of height 1.8
const HIND := Vector2(0.22, 0.84) # where the hind legs hang from, and the forelegs
const FORE := Vector2(0.2, -0.5)

static var _mesh: ArrayMesh
static var _material: ShaderMaterial


static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var parts: Array = [[_body(), Vector2.ZERO]]
	# Each leg says in its texture place that it is one (x), and where in the stride it comes down (y).
	for leg: Array in [[HIND, -1.0, true, 0.0], [HIND, 1.0, true, 0.14], [FORE, -1.0, false, 0.46], [FORE, 1.0, false, 0.6]]:
		var at: Vector2 = leg[0]
		parts.append([_leg(Vector3(at.x * float(leg[1]), 0.0, at.y), leg[2], leg[1] < 0.0), Vector2(2.0 if leg[2] else 1.0, leg[3])])
	var corners := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var marks := PackedVector2Array()
	for part: Array in parts:
		var a := (part[0] as ArrayMesh).surface_get_arrays(0)
		corners.append_array(a[Mesh.ARRAY_VERTEX])
		normals.append_array(a[Mesh.ARRAY_NORMAL])
		colours.append_array(a[Mesh.ARRAY_COLOR])
		var said := PackedVector2Array()
		said.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		said.fill(part[1])
		marks.append_array(said)
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = corners
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_COLOR] = colours
	all[Mesh.ARRAY_TEX_UV] = marks
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	_mesh.surface_set_material(0, material())
	return _mesh


const COAT := Color(0.43, 0.25, 0.15)
const UNDER := Color(0.29, 0.17, 0.11)
const MANE := Color(0.12, 0.08, 0.07)
const SOCK := Color(0.86, 0.8, 0.7)
const CLOTH := Color(0.58, 0.13, 0.13)
const GOLD := Color(0.86, 0.64, 0.26)
const HIDE := Color(0.33, 0.19, 0.11)


static func _body() -> ArrayMesh:
	var l := LowPoly.new()
	l.ovoid(Vector3(0, 1.16, 0.62), Vector3(0.37, 0.4, 0.56), COAT, UNDER, 7, 12) # quarters
	l.ovoid(Vector3(0, 1.13, 0.05), Vector3(0.36, 0.39, 0.72), COAT, UNDER, 7, 12) # barrel
	l.ovoid(Vector3(0, 1.17, -0.52), Vector3(0.32, 0.38, 0.42), COAT, UNDER, 7, 12) # chest
	l.prism(Vector3(0, 1.2, -0.56), Vector3(0, 1.66, -0.9), 0.31, 0.225, 10, COAT)
	l.prism(Vector3(0, 1.64, -0.88), Vector3(0, 2.05, -1.1), 0.228, 0.165, 10, COAT)
	# The head: brow, cheeks, the long face, a pale blaze down it, and the muzzle.
	l.ovoid(Vector3(0, 2.1, -1.16), Vector3(0.155, 0.185, 0.2), COAT, UNDER, 6, 10)
	l.prism(Vector3(0, 2.1, -1.2), Vector3(0, 1.86, -1.7), 0.158, 0.1, 8, COAT)
	l.prism(Vector3(0, 2.2, -1.32), Vector3(0, 1.985, -1.72), 0.045, 0.035, 4, SOCK)
	l.ovoid(Vector3(0, 1.85, -1.72), Vector3(0.108, 0.1, 0.12), Color(0.24, 0.16, 0.14), MANE, 5, 9)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 0.08, 2.22, -1.08), Vector3(s * 0.12, 2.44, -1.04), 0.055, 0.0, 5, COAT)
		l.ovoid(Vector3(s * 0.142, 2.11, -1.3), Vector3(0.025, 0.035, 0.035), Color(0.05, 0.04, 0.05), Color(0.05, 0.04, 0.05), 4, 7)
		l.ovoid(Vector3(s * 0.07, 1.86, -1.81), Vector3(0.018, 0.022, 0.018), MANE, MANE, 3, 5)
		# The bridle: cheek strap, and the rein to the saddle.
		l.prism(Vector3(s * 0.16, 2.2, -1.1), Vector3(s * 0.115, 1.93, -1.6), 0.016, 0.016, 4, HIDE)
		l.ovoid(Vector3(s * 0.12, 1.92, -1.61), Vector3(0.02, 0.035, 0.035), GOLD, GOLD, 4, 6)
		l.prism(Vector3(s * 0.12, 1.91, -1.6), Vector3(s * 0.24, 1.62, -0.72), 0.012, 0.012, 3, HIDE)
		l.prism(Vector3(s * 0.24, 1.62, -0.72), Vector3(s * 0.1, 1.7, -0.32), 0.012, 0.012, 3, HIDE)
	l.box(Vector3(0, 1.93, -1.6), Vector3(0.23, 0.2, 0.035), HIDE, Vector3(-28, 0, 0))
	l.box(Vector3(0, 2.2, -1.24), Vector3(0.27, 0.035, 0.05), GOLD, Vector3(-28, 0, 0))
	# The mane, falling to the right, and the forelock.
	for k in 11:
		var q := k / 10.0
		var root := Vector3(0, 1.52 + q * 0.7, -0.6 - q * 0.4 + 0.12 * q * q)
		l.prism(root + Vector3(0, 0.03, 0.02), root + Vector3(0.21 + 0.03 * (k % 2), -0.27 - 0.04 * (k % 3), 0.05), 0.075, 0.012, 4, MANE.lightened(0.05 * (k % 2)))
		l.prism(root + Vector3(0, -0.02, 0.04), root + Vector3(0, 0.1, -0.02), 0.06, 0.02, 4, MANE)
	l.prism(Vector3(0, 2.28, -1.12), Vector3(0.02, 2.1, -1.37), 0.055, 0.0, 4, MANE)
	# The tail: the dock, and hair to the hocks.
	l.prism(Vector3(0, 1.38, 1.08), Vector3(0, 1.3, 1.25), 0.07, 0.06, 6, UNDER)
	for k in 7:
		var side := (k - 3) * 0.03
		l.prism(Vector3(side * 0.6, 1.32, 1.22), Vector3(side * 1.5, 1.0, 1.32), 0.055, 0.06, 4, MANE)
		l.prism(Vector3(side * 1.5, 1.02, 1.32), Vector3(side * 2.4, 0.5 + 0.05 * absi(k - 3) - 0.04 * (k % 2), 1.27), 0.06, 0.008, 4, MANE.lightened(0.05 * (k % 2)))
	# Cloth, hemmed in gold, and the saddle on it.
	l.box(Vector3(0, 1.525, 0.1), Vector3(0.44, 0.05, 1.0), CLOTH)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 0.3, 1.43, 0.1), Vector3(0.24, 0.045, 1.0), CLOTH, Vector3(0, 0, s * -40.0))
		l.box(Vector3(s * 0.395, 1.2, 0.1), Vector3(0.045, 0.34, 1.0), CLOTH, Vector3(0, 0, s * -3.0))
		l.box(Vector3(s * 0.405, 1.045, 0.1), Vector3(0.05, 0.05, 1.02), GOLD, Vector3(0, 0, s * -3.0))
		l.box(Vector3(s * 0.4, 1.2, 0.605), Vector3(0.05, 0.34, 0.03), GOLD, Vector3(0, 0, s * -3.0))
		l.box(Vector3(s * 0.4, 1.2, -0.405), Vector3(0.05, 0.34, 0.03), GOLD, Vector3(0, 0, s * -3.0))
		for k in 7: # its fringe
			l.prism(Vector3(s * 0.408, 1.03, -0.34 + k * 0.147), Vector3(s * 0.415, 0.93, -0.34 + k * 0.147), 0.024, 0.0, 3, GOLD.darkened(0.12))
		l.prism(Vector3(s * 0.4, 1.4, 0.0), Vector3(s * 0.43, 1.02, 0.02), 0.022, 0.018, 4, HIDE) # the stirrup's leather
		l.box(Vector3(s * 0.43, 0.96, 0.02), Vector3(0.1, 0.03, 0.12), Color(0.7, 0.72, 0.78))
	l.ovoid(Vector3(0, 1.57, 0.08), Vector3(0.21, 0.07, 0.36), HIDE, HIDE.darkened(0.2), 5, 10)
	l.box(Vector3(0, 1.66, 0.4), Vector3(0.38, 0.22, 0.07), HIDE, Vector3(16, 0, 0))
	l.box(Vector3(0, 1.65, -0.25), Vector3(0.2, 0.2, 0.07), HIDE, Vector3(-16, 0, 0))
	l.ovoid(Vector3(0, 1.76, -0.28), Vector3(0.055, 0.05, 0.05), GOLD, GOLD.darkened(0.2), 4, 7)
	return l.commit()


## A leg, hanging straight: haunch or forearm, knee, cannon, fetlock and hoof.
static func _leg(top: Vector3, hind: bool, socked: bool) -> ArrayMesh:
	var l := LowPoly.new()
	var x := top.x
	var z := top.z
	if hind:
		l.ovoid(Vector3(x, 0.98, z - 0.04), Vector3(0.155, 0.24, 0.24), COAT, UNDER, 6, 9)
		l.prism(Vector3(x, 0.92, z - 0.02), Vector3(x, 0.54, z + 0.05), 0.14, 0.078, 8, COAT)
	else:
		l.ovoid(Vector3(x, 0.98, z), Vector3(0.13, 0.22, 0.17), COAT, UNDER, 6, 9)
		l.prism(Vector3(x, 0.92, z), Vector3(x, 0.52, z), 0.115, 0.07, 8, COAT)
	var knee := z + (0.05 if hind else 0.0)
	l.ovoid(Vector3(x, 0.52, knee), Vector3(0.075, 0.085, 0.085), COAT.darkened(0.12), UNDER, 4, 8)
	l.prism(Vector3(x, 0.5, knee), Vector3(x, 0.17, z + 0.01), 0.056, 0.046, 7, UNDER)
	l.prism(Vector3(x, 0.24, z + 0.015), Vector3(x, 0.1, z - 0.02), 0.052, 0.06, 7, SOCK if socked else UNDER)
	l.prism(Vector3(x, 0.12, z - 0.02), Vector3(x, 0.0, z - 0.04), 0.068, 0.095, 8, MANE)
	return l.commit()


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://assets/shaders/horse.gdshader")
	return _material


## A horse of its own, standing still until told otherwise.
static func make() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh()
	n.material_override = material().duplicate()
	n.extra_cull_margin = 0.6 # galloping legs and swishing tail extend beyond the resting mesh
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_gait(n, 0.0)
	return n


static func set_gait(horse: MeshInstance3D, gait: float) -> void:
	var m := horse.material_override as ShaderMaterial
	var was: Variant = m.get_shader_parameter("gait")
	if was == null or absf(float(was) - gait) > 0.08:
		m.set_shader_parameter("gait", gait)
