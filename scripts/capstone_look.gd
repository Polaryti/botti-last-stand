class_name CapstoneLook
extends Node3D
## Short physical props whose motion shows what the player did.

const CUES := {
	"shield": "metal", "spring": "spring", "cut": "blade", "challenge": "bell",
	"bones": "wood", "fire": "impact", "frost": "glass", "lightning": "storm",
	"tether": "cloth", "fold": "cloth", "glass": "glass", "coins": "bell",
	"pincer": "wood", "lance": "lance", "bell": "bell", "surf": "cloth", "stone": "impact",
	"platter": "metal", "cutlery": "blade", "standard": "cloth", "wheel": "wood",
	"trident": "lance", "ranging": "impact", "pin": "blade", "marker": "bell", "turned_hunt": "lance",
}
const COL := {
	"shield": Color("bce0ed"), "cut": Color("f6e1d3"), "challenge": Color("ffcd75"),
	"bones": Color("ddd3ae"), "spring": Color("f0bd5a"), "fire": Color("fa712d"),
	"frost": Color("86e1ef"), "lightning": Color("abc6ff"), "tether": Color("c4e5e3"),
	"fold": Color("b48ad4"), "glass": Color("a6e45f"), "coins": Color("f0cb52"),
	"pincer": Color("da8b50"), "lance": Color("d7dbe0"), "bell": Color("ebc169"),
	"surf": Color("80d5d9"), "stone": Color("bcb3a6"), "platter": Color("ffd288"),
	"cutlery": Color("ffe6be"), "standard": Color("bc4e45"), "wheel": Color("bb8c65"),
	"trident": Color("76d3ce"), "ranging": Color("815448"), "pin": Color("d7dbe5"),
	"marker": Color("f6d776"),
}
static var _models := {}

var kind := ""
var from := Vector3.ZERO
var to := Vector3.ZERO
var age := 0.0
var lifespan := 0.44
var _prop: MeshInstance3D

static func emit(p: Player, effect: String, start: Vector3, end: Vector3) -> void:
	render(p.world, effect, start, end, p != p.world.player)
	if Net.active():
		Net.capstone_fx(effect, start, end)

static func render(w: World, effect: String, start: Vector3, end: Vector3, allied := false) -> void:
	if allied and not Net.pvp() and w.player and w.threatened_near(w.player.global_position):
		w.sfx_here("capstone_" + CUES[effect], start, -12.0)
		return
	if effect == "turned_hunt":
		TurnedHunt.run(w, start, end)
		w.sfx_here("turned_hunt", start, -2.0)
		return
	var fx := CapstoneLook.new()
	fx.kind = effect
	fx.from = start
	fx.to = end
	w.add_child(fx)
	w.sfx_here("capstone_" + CUES[effect], start, -6.0)

func _ready() -> void:
	_prop = model(kind)
	_prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_prop)
	_process(0.0)

func _process(delta: float) -> void:
	age += delta
	var t := minf(1.0, age / lifespan)
	global_position = from.lerp(to, ease(t, -1.5))
	var ray := to - from
	if kind in ["cut", "lance", "lightning", "tether", "pincer"]:
		global_position = from.lerp(to, 0.5)
		if ray.length_squared() > 0.005:
			look_at(to, Vector3.FORWARD if absf(ray.normalized().y) > 0.95 else Vector3.UP)
		_prop.scale = Vector3(sin(PI * (0.1 + t * 0.9)), 0.8, minf(ray.length() * 0.92, 48.0))
		_prop.rotation.z = (t - 0.5) * 0.8 if kind in ["cut", "pincer"] else 0.0
	else:
		_prop.rotation = Vector3(t * (6.0 if kind == "cutlery" else 0.8), t * 2.8, t * 0.7)
		_prop.scale = Vector3.ONE * (0.45 + sin(PI * t) * 1.55)
	if t >= 1.0:
		queue_free()

static func model(effect: String) -> MeshInstance3D:
	if not _models.has(effect):
		_models[effect] = _build(effect, COL[effect])
	var node := MeshInstance3D.new()
	node.mesh = _models[effect]
	return node

static func _build(effect: String, c: Color) -> Mesh:
	var l := LowPoly.new()
	var dark := c.darkened(0.44)
	var light := c.lightened(0.48)
	match effect:
		"shield":
			l.prism(Vector3.ZERO, Vector3.BACK * 0.18, 0.64, 0.55, 6, c)
			l.prism(Vector3.BACK * 0.19, Vector3.BACK * 0.25, 0.44, 0.2, 6, dark)
			l.box(Vector3.BACK * 0.26, Vector3(0.18, 0.68, 0.08), light)
		"wheel":
			l.prism(-Vector3.RIGHT * 0.15, Vector3.RIGHT * 0.15, 0.6, 0.6, 12, dark)
			l.prism(-Vector3.RIGHT * 0.19, Vector3.RIGHT * 0.19, 0.48, 0.48, 10, c)
			for i in 6:
				var spoke := Vector3.UP.rotated(Vector3.RIGHT, i * TAU / 6.0)
				l.prism(Vector3.RIGHT * 0.2, spoke * 0.67 + Vector3.RIGHT * 0.2, 0.07, 0.04, 4, light)
		"platter":
			l.prism(Vector3.ZERO, Vector3.UP * 0.12, 0.66, 0.69, 12, c)
			l.ovoid(Vector3.UP * 0.14, Vector3(0.59, 0.23, 0.59), light, dark, 6, 12)
			l.ovoid(Vector3.UP * 0.38, Vector3(0.09, 0.075, 0.09), c, dark, 3, 6)
		"cutlery", "pin", "trident":
			l.prism(Vector3.DOWN * 0.54, Vector3.UP * 0.32, 0.045, 0.037, 5, dark)
			for i in (3 if effect != "pin" else 1):
				var side := (i - 1) * 0.13 if effect != "pin" else 0.0
				l.prism(Vector3.UP * 0.24, Vector3(side, 0.72, 0), 0.07, 0.002, 4, light)
		"standard":
			l.prism(Vector3.ZERO, Vector3.UP * 2.6, 0.065, 0.04, 6, Color("9b7450"))
			for i in 3:
				l.box(Vector3(0.23 + i * 0.16, 2.16 - i * 0.07, sin(i) * 0.12), Vector3(0.27, 0.75 - i * 0.12, 0.045), c)
			l.ovoid(Vector3.UP * 2.63, Vector3(0.11, 0.14, 0.11), Color("f5d274"), c, 4, 6)
		"challenge", "marker":
			for i in 4:
				var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 4.0)
				l.prism(out * 0.85, out * 0.26, 0.08, 0.035, 4, c)
				l.prism(out * 0.85, out * 0.69 + Vector3.UP * 0.35, 0.06, 0.02, 4, light)
		"bell", "coins":
			l.prism(Vector3.DOWN * 0.3, Vector3.UP * 0.32, 0.45, 0.22, 10, c)
			l.ovoid(Vector3.DOWN * 0.32, Vector3(0.11, 0.16, 0.11), light, dark, 4, 6)
		"cut", "lance", "lightning", "tether", "pincer":
			for i in 6:
				var a := float(i) / 6.0
				var b := float(i + 1) / 6.0
				var spread := 0.48 if effect == "pincer" else 0.28 if effect == "cut" or effect == "lightning" else 0.07
				var v := Vector3(sin(a * TAU * 1.4) * spread, sin(a * PI) * 0.15, a - 0.5)
				var u := Vector3(sin(b * TAU * 1.4) * spread, sin(b * PI) * 0.15, b - 0.5)
				l.prism(v, u, 0.045, 0.025, 5, c.lerp(light, a))
		"bones":
			for i in 5:
				var a := Vector3(cos(i), 0.0, sin(i)) * 0.42
				var b := a + Vector3.UP * 0.65
				l.prism(a, b, 0.08, 0.07, 5, c)
				l.ovoid(b, Vector3(0.12, 0.09, 0.08), light, dark, 3, 5)
		"ranging":
			l.prism(Vector3.DOWN * 0.38, Vector3.UP * 0.23, 0.17, 0.15, 8, dark)
			l.prism(Vector3.UP * 0.22, Vector3.UP * 0.52, 0.15, 0.006, 8, light)
		_:
			for i in 7:
				var a := i * 2.39996
				var f := Vector3(cos(a), 0, sin(a))
				var top := f * (0.64 + 0.1 * (i % 3)) + Vector3.UP * (0.28 + 0.14 * (i % 4))
				l.prism(f * 0.23, top, 0.11, 0.004, 4, c.lerp(light, i / 7.0))
	return l.commit()
