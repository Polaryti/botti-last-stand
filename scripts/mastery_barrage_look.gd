class_name MasteryBarrageLook
extends RefCounted
## Low-poly battlefield tells and short-lived impact meshes. One mesh per material, shared by every
## attack of that kind. The glyph and silhouette identify an effect even at low graphics quality.

const COLOURS := {
	"blade": Color("cdf6ff"), "ember": Color("ff7932"), "shade": Color("d995ff"),
	"frost": Color("78cfff"), "steel": Color("e9c776"), "spirit": Color("7dfad7"),
	"sun": Color("fff07d"), "stone": Color("ffb96a"), "bone": Color("e9e1b5"),
	"venom": Color("c5ed62"), "thunder": Color("b0c3ff"), "star": Color("fff5be"), "water": Color("57e3f6"),
	"beast": Color("8dfa9e"), "shield": Color("80d6fc"),
}
const SOUNDS := {
	"blade": "swing", "ember": "blast", "shade": "vanish", "frost": "thunk",
	"steel": "block", "spirit": "wraith", "sun": "chime", "stone": "boulder_impact",
	"bone": "thunk", "venom": "elixir_shatter", "thunder": "chain_lightning",
	"star": "falling_star", "water": "call_tide",
	"beast": "wolf", "shield": "block",
}

static var _glyphs := {}
static var _bursts := {}


static func glyph(skin: String) -> MeshInstance3D:
	if not _glyphs.has(skin):
		var colour: Color = COLOURS[skin]
		var l := LowPoly.new()
		var count := 8 if skin in ["ember", "water", "shade"] else 6
		for i in count:
			var start := TAU * i / count
			var a := Vector3(cos(start), 0.0, sin(start))
			var b := a.rotated(Vector3.UP, -TAU / count * 0.82)
			l._tri(a * 0.88, b * 0.88, b, Vector3.DOWN, colour)
			l._tri(a * 0.88, b, a, Vector3.DOWN, colour)
			var tip := a.rotated(Vector3.UP, -TAU / count * 0.36)
			l._tri(a * 0.66, tip * 0.89, b * 0.63, Vector3.DOWN, colour.lightened(0.35))
			if skin in ["star", "thunder", "sun", "frost"]:
				l._tri(a * 0.25, b * 0.4, Vector3.ZERO, Vector3.DOWN, colour.lightened(0.35))
		_glyphs[skin] = _mesh(l, true)
	return _instance(_glyphs[skin])


static func burst(skin: String) -> MeshInstance3D:
	if not _bursts.has(skin):
		var colour: Color = COLOURS[skin]
		var l := LowPoly.new()
		match skin:
			"beast":
				for lane: float in [-0.46, 0.0, 0.46]:
					var body := Vector3(lane, 0.67, -absf(lane) * 0.76)
					l.ovoid(body, Vector3(0.15, 0.18, 0.36), colour, colour.darkened(0.38), 3, 6)
					var head := body + Vector3(0.0, 0.16, 0.27)
					l.ovoid(head, Vector3(0.13, 0.13, 0.18), colour.lightened(0.34), colour, 3, 5)
					l.prism(head, head + Vector3(0, -0.035, 0.22), 0.09, 0.03, 5, colour)
					l.prism(body - Vector3.BACK * 0.24, body + Vector3(0, 0.1, -0.58), 0.075, 0.002, 4, colour)
					for side: float in [-1.0, 1.0]:
						var ear := head + Vector3(side * 0.083, 0.065, -0.02)
						l.prism(ear, ear + Vector3(side * 0.04, 0.17, -0.045), 0.057, 0.002, 4, colour.lightened(0.4))
						l.prism(body + Vector3(side * 0.105, -0.055, 0.18), body + Vector3(side * 0.12, -0.45, 0.36 - side * 0.24), 0.053, 0.024, 4, colour)
						l.prism(body + Vector3(side * 0.105, -0.055, -0.20), body + Vector3(side * 0.12, -0.46, -0.36 - side * 0.23), 0.060, 0.022, 4, colour.darkened(0.16))
			"shield":
				for i in 3:
					var place := Vector3((i - 1) * 0.43, 0.75 - absf(i - 1) * 0.12, 0.09 * i)
					l.prism(place, place + Vector3.BACK * 0.12, 0.47, 0.39, 6, colour.lightened(0.48))
					for face: float in [-1.0, 1.0]:
						var panel := place + Vector3.BACK * (0.06 + face * 0.066)
						l.prism(panel, panel + Vector3.BACK * face * 0.035, 0.32, 0.31, 6, colour.darkened(0.42))
						var crest := panel + Vector3.BACK * face * 0.05
						l.box(crest, Vector3(0.08, 0.49, 0.04), colour.lightened(0.40))
						l.box(crest, Vector3(0.29, 0.076, 0.04), colour)
			"blade", "steel", "water":
				for i in 5:
					var f := float(i - 2)
					var foot := Vector3(f * 0.26, 0.12 + absf(f) * 0.07, absf(f) * -0.07)
					var tip := foot + Vector3(f * 0.12, 0.85 - absf(f) * 0.13, 0.64)
					l.prism(foot, tip, 0.12, 0.018, 4, colour)
					l.prism(foot.lerp(tip, 0.38), tip, 0.075, 0.001, 4, colour.lightened(0.54))
					if skin == "steel":
						l.box(foot + Vector3.UP * 0.33, Vector3(0.19, 0.65, 0.12), colour.darkened(0.28), Vector3(15, 0, f * -14))
			"thunder", "star", "sun":
				for i in 5:
					var a := i * TAU / 5.0
					var out := Vector3(cos(a), 0.0, sin(a))
					var knee := out * 0.22 + Vector3.UP * 0.64
					l.prism(Vector3.UP * (1.72 + i * 0.13) + out * 0.12, knee, 0.055, 0.038, 4, colour.lightened(0.42))
					l.prism(knee, out * 0.7 + Vector3.UP * 0.12, 0.038, 0.008, 4, colour)
				l.ovoid(Vector3.UP * 0.18, Vector3(0.27, 0.24, 0.27), colour.lightened(0.6), colour, 3, 5)
			"ember", "venom":
				for i in 9:
					var a := i * 2.39996
					var out := Vector3(cos(a), 0.0, sin(a)) * (0.25 + float(i % 4) * 0.13)
					var stem := out * 0.5 + Vector3.UP * 0.08
					var head := out + Vector3.UP * (0.48 + float(i % 3) * 0.23)
					l.prism(stem, head, 0.14, 0.015, 5, colour.darkened(0.15))
					l.ovoid(head, Vector3(0.10, 0.22, 0.10), colour.lightened(0.35), colour, 3, 5)
			"shade", "spirit":
				for i in 6:
					var angle := TAU * i / 6.0
					var out := Vector3(cos(angle), 0.0, sin(angle)) * 0.6
					var head := out + Vector3.UP * (1.0 + float(i % 3) * 0.25)
					l.prism(out * 0.45 + Vector3.UP * 0.1, head, 0.018, 0.13, 5, colour.darkened(0.24))
					l.ovoid(head, Vector3(0.12, 0.19, 0.12), colour.lightened(0.4), colour, 3, 6)
					l.prism(head, head + (-out * 0.3) + Vector3.UP * 0.48, 0.12, 0.0, 5, colour)
			_:
				for i in 7:
					var a := i * 2.39996
					var out := Vector3(cos(a), 0.0, sin(a)) * (0.17 + float(i % 4) * 0.12)
					var tip := out * 1.22 + Vector3.UP * (0.72 + float(i % 3) * 0.33)
					var mid := out.lerp(tip, 0.73)
					l.prism(out, mid, 0.09, 0.12, 5, colour.darkened(0.17))
					l.prism(mid, tip, 0.12, 0.008, 5, colour.lightened(0.35))
		_bursts[skin] = _mesh(l, skin in ["beast", "spirit", "shade"])
	return _instance(_bursts[skin])


static func _mesh(l: LowPoly, transparent: bool) -> ArrayMesh:
	var mesh := l.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 1.0, 1.0, 0.74)
	mesh.surface_set_material(0, mat)
	return mesh


static func _instance(mesh: Mesh) -> MeshInstance3D:
	var display := MeshInstance3D.new()
	display.mesh = mesh
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return display


static func impact(w: World, at: Vector3, from: Vector3, skin: String, radius: float, index: int) -> void:
	var colour: Color = COLOURS[skin]
	w.fx_ring(at + Vector3.UP * 0.12, radius, colour)
	if skin in ["thunder", "star", "sun"]:
		var strike_from := at + Vector3(-1.0, 4.2, 0.6)
		w.fx_spark(strike_from, at + Vector3.UP * 0.3, skin == "sun")
	elif skin in ["water", "venom"]:
		w.fx_water(at + Vector3.UP * 0.14, radius * 0.48, colour)
	elif skin in ["shade", "spirit"]:
		w.fx_mist(at + Vector3.UP * 0.45, radius * 0.38)
	elif skin in ["blade", "ember", "steel"]:
		w.fx_spark(from + Vector3.UP * 0.42, at + Vector3.UP * 0.45, skin == "ember")
	if index in [0, 3]:
		w.sfx_at(SOUNDS[skin], at, -7.0)
