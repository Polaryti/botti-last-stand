class_name TurnedHunt
extends Node3D
## The Turned Hunt (the Adorer of Venadora's finale, ProfessionCapstone): Venadora's own herd of light,
## the beasts she hunted, run for the Pack for once: a great stag at the head, stags and a hind beside,
## galloping along the line from the Adorer through the quarry and past it, fading as they go. Drawn on
## every phone (Net.capstone_fx "turned_hunt"); the Adorer's phone (or the host, for a bot) strikes.

const TIME := 0.9
## Side and distance ahead of the line's start: the great stag leads straight down the line; the rest
## run on either side of the Adorer, so the herd streams past them rather than through their eyes.
const HERD := [["great_stag", Vector3(0, 0, 4.0)], ["stag", Vector3(-1.6, 0, 2.4)], ["stag", Vector3(1.7, 0, 2.0)], ["hind", Vector3(-2.6, 0, 0.6)]]

var world: World
var from := Vector3.ZERO
var to := Vector3.ZERO
var _age := 0.0
var _look: StandardMaterial3D
var _beasts: Array[Node3D] = []


static func run(w: World, start: Vector3, end: Vector3) -> TurnedHunt:
	var h := TurnedHunt.new()
	h.world = w
	h.from = start
	h.to = end
	w.add_child(h)
	return h


func _ready() -> void:
	_look = StandardMaterial3D.new()
	_look.vertex_color_use_as_albedo = true
	_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.disable_fog = true
	_look.albedo_color = Color(0.85, 1.0, 0.75, 0.0)
	var line := Vector3(to.x - from.x, 0, to.z - from.z)
	var yaw := atan2(line.x, line.z) if line.length() > 0.01 else 0.0
	for h: Array in HERD:
		var b := SelvaModels.beast(h[0], _look)
		b.set_meta("offset", h[1])
		b.rotation.y = yaw
		add_child(b)
		_beasts.append(b)
	_process(0.0)


func _process(delta: float) -> void:
	_age += delta
	var t := clampf(_age / TIME, 0.0, 1.0)
	var line := Vector3(to.x - from.x, 0, to.z - from.z)
	var side := line.normalized().cross(Vector3.UP) if line.length() > 0.01 else Vector3.RIGHT
	var ahead := line.normalized() if line.length() > 0.01 else Vector3.FORWARD
	for b: Node3D in _beasts:
		var off: Vector3 = b.get_meta("offset")
		var at := from.lerp(to, t) + side * off.x + ahead * off.z
		at.y = world.ground_at(at)
		b.global_position = at
		SelvaModels.gallop(b, _age)
	# In bright, out soft.
	_look.albedo_color.a = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.7, 1.0, t)) * 0.85
	if t >= 1.0:
		queue_free()
