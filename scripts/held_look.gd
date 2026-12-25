class_name HeldLook
extends RefCounted
## What the player's own hands hold, seen from behind them: its material (assets/shaders/held.gdshader),
## the light of the place it is in, and the hand and forearm themselves. Only for the eyes of whoever plays.

const EVERY := 0.1 # seconds between two readings of the light about
const FEEL := 1.4 # metres to each side at which the lamps are compared, to know which way they are

static var _looks := {} # a material -> what it is drawn with in the hand
static var _wet := 0.0
static var _worn := {} # a piece now in the hand -> its looks
static var _hands := {} # a colour -> [the fist, the forearm]

var _left := 0.0
var _sky := Vector3(0.2, 0.25, 0.35)
var _moon := 1.0
var _lamp := Vector3.ZERO
var _from := Vector3.UP
var _want := []


## A plain piece in the hand takes the held look; flames, ghosts and glass keep their own.
static func dress(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	var worn: Array[ShaderMaterial] = []
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
		if m == null or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.emission_enabled:
			mi.set_surface_override_material(s, null)
			continue
		if not _looks.has(m):
			var look := ShaderMaterial.new()
			look.shader = load("res://assets/shaders/held.gdshader")
			look.set_shader_parameter("textured", m.albedo_texture != null)
			if m.albedo_texture:
				look.set_shader_parameter("tex", m.albedo_texture)
			look.set_shader_parameter("tone", m.albedo_color)
			look.set_shader_parameter("coloured", m.vertex_color_use_as_albedo)
			look.set_shader_parameter("wet", _wet)
			_looks[m] = look
		mi.set_surface_override_material(s, _looks[m])
		worn.append(_looks[m])
	_worn[mi.get_instance_id()] = worn


static func set_wet(amount: float) -> void:
	if is_equal_approx(amount, _wet):
		return
	_wet = amount
	for m: ShaderMaterial in _looks.values():
		m.set_shader_parameter("wet", amount)


## Reads the light where the player stands, and lets the held things follow it.
func tick(delta: float, w: World, eye: Vector3) -> void:
	_left -= delta
	if _left <= 0.0 or _want.is_empty():
		_left = EVERY
		var land := w.terrain.ground_height(eye.x, eye.z)
		var here := LightBake.at(eye, land)
		var lamp: Color = here[2]
		var from := Vector3.ZERO
		if lamp.get_luminance() > 0.01:
			for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
				var there: Color = LightBake.at(eye + way * FEEL, land)[2]
				from += way * there.get_luminance()
			from /= lamp.get_luminance()
		_want = [here[0], here[1], lamp, (from + Vector3.UP * 0.5).normalized()]
	var k := 1.0 - exp(-delta * 7.0)
	var open := lerpf(0.45, 1.0, clampf(float(_want[1]) / 0.8, 0.0, 1.0))
	var ambient := w.ambient_now()
	_sky = _sky.lerp(Vector3(ambient.r, ambient.g, ambient.b) * open * lerpf(0.26, 1.0, w.day_here), k)
	_moon = lerpf(_moon, lerpf(1.0, float(_want[0]), LightBake.SHADOW) * lerpf(0.12, 1.0, w.day_here), k)
	var glow: Color = _want[2]
	_lamp = _lamp.lerp(Vector3(glow.r, glow.g, glow.b) * 1.5, k)
	var turned := _from.lerp(_want[3], k) # (slerp complains of two directions almost the same)
	_from = turned.normalized() if turned.length_squared() > 0.01 else _want[3]
	# To the materials in the hand and nowhere else: what all shaders share is not written every frame (LL-108).
	var now := [_sky, Vector4(World.MOON_DIR.x, World.MOON_DIR.y, World.MOON_DIR.z, _moon), _lamp, _from]
	for id: int in _worn.keys():
		var mi := instance_from_id(id) as MeshInstance3D
		if mi == null:
			_worn.erase(id)
			continue
		if not mi.visible:
			continue
		for look: ShaderMaterial in _worn[id]:
			var shown: Array = look.get_meta("light", [])
			if not shown.is_empty() and (shown[0] as Vector3).distance_to(_sky) < 0.003 and absf((shown[1] as Vector4).w - _moon) < 0.005 and (shown[2] as Vector3).distance_to(_lamp) < 0.003 and (shown[3] as Vector3).distance_to(_from) < 0.02:
				continue
			look.set_meta("light", now)
			look.set_shader_parameter("held_sky", _sky)
			look.set_shader_parameter("held_moon", now[1])
			look.set_shader_parameter("held_lamp", _lamp)
			look.set_shader_parameter("held_lamp_from", _from)


## A gloved fist closed round a grip that runs up through it, and the forearm behind it, in its owner's
## colour: [fist, forearm]. The forearm runs from the wrist at the origin along +Z.
static func hand(col: Color) -> Array:
	if not _hands.has(col):
		var glove := Color(0.33, 0.215, 0.135)
		var f := LowPoly.new()
		f.box(Vector3(0.012, 0, 0.012), Vector3(0.068, 0.094, 0.074), glove)
		for i in 4: # fingers, each a little shorter than the one over it, curled round to the palm
			var y := 0.036 - i * 0.024
			f.box(Vector3(-0.004, y, -0.034), Vector3(0.07 - i * 0.004, 0.0215, 0.026), glove.lightened(0.06 + 0.02 * (i % 2)), Vector3(0, 6, 0))
			f.box(Vector3(-0.036, y, -0.014), Vector3(0.02, 0.0205, 0.042), glove.lightened(0.03), Vector3(0, -10, 0))
		f.box(Vector3(-0.018, 0.05, 0.004), Vector3(0.056, 0.024, 0.03), glove.lightened(0.09), Vector3(0, 24, 14)) # the thumb over the top
		f.box(Vector3(0.05, 0.008, 0.008), Vector3(0.014, 0.07, 0.05), Color(0.42, 0.43, 0.46)) # a plate on its back
		for k in 3:
			f.box(Vector3(0.05, 0.03 - k * 0.022, -0.03), Vector3(0.016, 0.014, 0.018), Color(0.5, 0.51, 0.54))
		var a := LowPoly.new()
		a.prism(Vector3(0, 0, 0.02), Vector3(0, 0, 0.1), 0.036, 0.045, 7, glove.darkened(0.1))
		a.prism(Vector3(0, 0, 0.09), Vector3(0, 0, 0.115), 0.054, 0.054, 7, Color(0.36, 0.25, 0.13)) # the cuff
		a.prism(Vector3(0, 0, 0.11), Vector3(0, 0, 0.62), 0.047, 0.075, 7, col.darkened(0.25))
		a.box(Vector3(0, 0.05, 0.24), Vector3(0.062, 0.018, 0.2), Color(0.4, 0.41, 0.44)) # a splint along it
		for z: float in [0.17, 0.31]:
			a.prism(Vector3(0, 0, z), Vector3(0, 0, z + 0.022), 0.058, 0.061, 7, Color(0.2, 0.13, 0.08))
		_hands[col] = [f.commit(), a.commit()]
	return _hands[col]
