class_name RodamonHerd
extends Node3D
## A herd of the Storm Steppe running at the beast's legs (docs/RODAMON.md): thirty bulls in one drawing, that come
## from the side and pass under it. Only seen: the blow, or their turning back, is RodamonWalk's.

const MANY := 30

var side := 0
var left := 9.0
var _from := 0.0
var _of: MultiMeshInstance3D
var _places: Array[Vector3] = []
var _gone := 0.0
var _broken := false

static var _bull: Mesh


func _init(which: int, secs: float) -> void:
	side = which
	left = secs
	_from = secs


func _ready() -> void:
	if _bull == null:
		_bull = _build()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _bull
	mm.instance_count = MANY
	_of = MultiMeshInstance3D.new()
	_of.multimesh = mm
	_of.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_of.custom_aabb = AABB(Vector3(-200, -40, -200), Vector3(400, 60, 400))
	add_child(_of)
	var r := RandomNumberGenerator.new()
	r.seed = 71
	for n in MANY:
		_places.append(Vector3(r.randf_range(-13.0, 13.0), 0, r.randf_range(0.0, 34.0)))


func _process(delta: float) -> void:
	left -= delta
	_gone += delta
	var walk := get_parent() as RodamonWalk
	if walk == null or left < -4.0:
		queue_free()
		return
	if left > 0.4 and int(walk.herd.x) != side:
		_broken = true
	var s := 1.0 if side == 1 else -1.0
	var ground := RodamonLand.GROUND - walk.beast.bob + 0.2
	for n in MANY:
		var p := _places[n]
		var far := 22.0 + maxf(left, -4.0) * 13.0 + p.z
		var z := p.x + 2.0 + left * 3.0
		var way := Vector3(-s, 0, -0.23)
		if _broken:
			z += (1.0 if p.x > 0.0 else -1.0) * _gone * 2.0
			far = maxf(far, 30.0 + p.z * 0.5) + _gone
			way = Vector3(0.3 * s, 0, 1.0 if p.x > 0.0 else -1.0).normalized()
		var hop := absf(sin(_gone * 9.0 + n * 1.7))
		_of.multimesh.set_instance_transform(n, Transform3D(Basis.looking_at(-way, Vector3.UP) * Basis(Vector3.RIGHT, (hop - 0.5) * 0.16), Vector3(s * far, ground + hop * 0.5, z)))


static func _build() -> Mesh:
	var l := LowPoly.new()
	var hide := Color(0.17, 0.16, 0.21)
	var mane := Color(0.1, 0.1, 0.14)
	l.ovoid(Vector3(0, 1.9, -0.7), Vector3(0.85, 0.95, 1.6), hide, mane, 4, 7)
	l.ovoid(Vector3(0, 2.3, 0.8), Vector3(1.0, 1.15, 1.1), mane.lightened(0.05), mane, 4, 7)
	l.ovoid(Vector3(0, 1.7, 2.0), Vector3(0.5, 0.6, 0.75), hide, mane, 4, 6)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 0.4, 2.1, 1.9), Vector3(s * 1.15, 2.2, 2.1), 0.17, 0.12, 5, Color(0.5, 0.52, 0.62))
		l.prism(Vector3(s * 1.15, 2.2, 2.1), Vector3(s * 1.2, 2.9, 2.5), 0.12, 0.0, 5, Color(0.7, 0.78, 1.0))
		for z: float in [-1.6, 1.0]:
			l.prism(Vector3(s * 0.5, 1.4, z), Vector3(s * 0.5, 0.0, z + 0.4 * s), 0.24, 0.13, 5, mane)
	return l.commit()
