class_name HarriedMarks
extends Node3D
## Harried (the Adorer of Venadora's Pack): three pips over the enemy's head, one lit for each mark and
## the rest hollow, so the Pack sees how near it is to being Brought Down. Each Pack hit shows them again
## (the newest pip pops); they fade after a moment. One set per enemy, following it. Drawn on every phone
## (Net.Fx.HARRIED carries the count and the enemy); the marks themselves are counted on the host.

const SHOW := 1.6 # seconds on show after a mark
const FADE := 0.4
const PIP := 0.24 # metres across
const GAP := 0.3

var z: Zombie
var count := 0
var _age := 0.0
var _pips: Array[MeshInstance3D] = []
var _looks: Array[StandardMaterial3D] = []


## Shows `count` of AscendantKit.HARRIED_NEED marks on `foe`, replacing any set already on it.
static func show_on(foe: Zombie, marks: int) -> void:
	if foe == null or not is_instance_valid(foe):
		return
	var marks_node: HarriedMarks = foe.get_node_or_null("HarriedMarks")
	if marks_node == null:
		marks_node = HarriedMarks.new()
		marks_node.name = "HarriedMarks"
		marks_node.z = foe
		marks_node.top_level = true
		foe.add_child(marks_node)
	marks_node.count = marks
	marks_node._age = 0.0
	marks_node._follow()
	foe.world.show_ring(foe.position + Vector3.UP * 0.12, 0.6 + 0.2 * mini(marks, AscendantKit.HARRIED_NEED), AscendantKit.PACK)


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(PIP, PIP)
	for i in AscendantKit.HARRIED_NEED:
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.no_depth_test = true
		look.disable_fog = true
		look.render_priority = 2
		look.cull_mode = BaseMaterial3D.CULL_DISABLED
		var pip := MeshInstance3D.new()
		pip.mesh = quad
		pip.material_override = look
		pip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pip.rotation.z = PI * 0.25 # a diamond
		pip.position = Vector3((i - (AscendantKit.HARRIED_NEED - 1) * 0.5) * GAP, 0, 0)
		add_child(pip)
		_pips.append(pip)
		_looks.append(look)
	_process(0.0)


func _follow() -> void:
	if is_instance_valid(z):
		global_position = z.position + Vector3.UP * (z.height + 0.45)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		var away := global_position - cam.global_position
		away.y = 0.0
		if away.length() > 0.01:
			global_basis = Basis.looking_at(away.normalized(), Vector3.UP)


func _process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(z) or not z.is_alive() or _age >= SHOW + FADE:
		queue_free()
		return
	_follow()
	var fade := 1.0 - smoothstep(SHOW, SHOW + FADE, _age)
	for i in _pips.size():
		var lit := i < count
		_looks[i].albedo_color = Color(AscendantKit.PACK, (0.95 if lit else 0.28) * fade)
		var pop := 1.0 + 0.7 * (1.0 - smoothstep(0.0, 0.18, _age)) if i == count - 1 else 1.0
		_pips[i].scale = Vector3.ONE * pop
