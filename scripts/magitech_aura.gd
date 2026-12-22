class_name MagitechAura
extends BoneAttachment3D
## What the Magitechian carries behind its shoulders and does not carry: a crystal hanging in the air inside
## three gold rings, each turning its own way. Every upgrade is a setting on one of the rings, so a build is
## read from behind at a glance, and turns faster the more of it there is.

const HANG := Vector3(0, 0.16, -0.86) # behind the shoulders, in the chest's own metres
const RINGS := [0.46, 0.6, 0.74]
const TILTS := [Vector3(0.0, 0.0, 1.0), Vector3(0.42, 0.25, 1.0), Vector3(-0.34, 0.42, 1.0)]
const TURNS := [0.7, -0.5, 0.36] # radians a second

static var _core: Mesh
static var _hoops := {} # a ring's number and what is set on it -> [the gold, the crystal]

var cards: Array = []
var _rings: Array[Node3D] = []
var _heart: Node3D
var _time := randf() * 20.0


func _init() -> void:
	var hub := Node3D.new()
	hub.position = HANG
	add_child(hub)
	_heart = _mesh(_core_mesh(), MagitechLook.crystal_material())
	hub.add_child(_heart)
	for i in RINGS.size():
		var tilt := Node3D.new()
		var n: Vector3 = (TILTS[i] as Vector3).normalized()
		tilt.basis = Basis(Quaternion(Vector3.BACK, n))
		hub.add_child(tilt)
		var spin := Node3D.new()
		tilt.add_child(spin)
		_rings.append(spin)
	set_cards([])


static func _mesh(m: Mesh, mat: Material = null) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = m
	out.material_override = mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _core_mesh() -> Mesh:
	if _core == null:
		var l := MagitechLook.fine()
		MagitechLook.gem(l, Vector3(0, -0.02, 0), Vector3.UP, 0.62, 0.15, MagitechLook.CRYSTAL)
		for k in 3: # splinters about it
			var a := TAU * k / 3.0
			MagitechLook.gem(l, Vector3(cos(a) * 0.24, 0.06 * k - 0.06, sin(a) * 0.24), Vector3(0.1, 1, 0.1), 0.2, 0.04, MagitechLook.VIOLET, 4)
		_core = l.commit()
	return _core


func set_cards(fitted: Array) -> void:
	cards = fitted.duplicate()
	for i in RINGS.size():
		var mine := []
		for k in cards.size():
			if k % RINGS.size() == i:
				mine.append(cards[k])
		MagitechLook.put_on(_rings[i], _hoop(i, mine))


static func _hoop(i: int, set_on: Array) -> Array:
	var key := "%d %s" % [i, set_on]
	if not _hoops.has(key):
		if _hoops.size() > 60:
			_hoops.clear() # (builds come and go; what is in use is kept by who wears it)
		var r: float = RINGS[i]
		var made := MagitechLook.settings(set_on, func(k: int) -> Array:
			var a := TAU * k / maxi(set_on.size(), 3) + 0.5
			var out := Vector3(cos(a), sin(a), 0)
			return [out * r, out, Vector3(-out.y, out.x, 0)], 0.1)
		var gold := MagitechLook.fine()
		# Two bands with a gap between their ends, so that its turning is seen.
		MagitechLook.ring(gold, Vector3.ZERO, Vector3.BACK, r, 0.02, MagitechLook.GOLD, 40, 0.0, 0.44)
		MagitechLook.ring(gold, Vector3.ZERO, Vector3.BACK, r, 0.02, MagitechLook.PALE if i != 1 else MagitechLook.IVORY, 40, 0.5, 0.94)
		var solid := gold.commit()
		var settings: Mesh = made[0]
		if settings.get_surface_count() > 0:
			var st := SurfaceTool.new()
			st.append_from(solid, 0, Transform3D.IDENTITY)
			st.append_from(settings, 0, Transform3D.IDENTITY)
			solid = st.commit()
			solid.surface_set_material(0, LowPoly.material())
		_hoops[key] = [solid, made[1]]
	return _hoops[key]


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta * (1.0 + cards.size() * 0.07)
	for i in _rings.size():
		_rings[i].rotation.z = _time * float(TURNS[i])
	_heart.rotation.y = _time * 0.6
	_heart.position.y = sin(_time * 1.3) * 0.04
