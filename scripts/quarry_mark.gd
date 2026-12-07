class_name QuarryMark
extends Node3D
## The hunt's mark (Venadora's Recurve, WeaponDefs "marks"): over an enemy marked as the quarry, the
## hunt's ochre sign, a stag's antlers over a slash, for as long as the mark lasts, so the whole party
## sees whom to strike. It pulses as it is laid and fades in its last second. One per enemy, following
## it; laid again, it lasts again. Drawn on every phone (Net.Fx.QUARRY_MARK); the mark itself
## (Zombie.mark) is kept on the host.

const COLOUR := Color(0.95, 0.5, 0.25)
const ABOVE := 0.95 # over the head, above the Pack's pips (HarriedMarks)
const SIZE := 0.42

var z: Zombie
var left := 0.0
var _age := 0.0
var _sign: MeshInstance3D
var _look: StandardMaterial3D


## Marks `foe`: everyone's blows on it do `mult` times the damage for `seconds`; shown on every phone.
static func lay(foe: Zombie, mult: float, seconds: float) -> void:
	foe.mark(mult, seconds)
	var fresh: bool = foe.get_node_or_null("QuarryMark") == null
	show_on(foe, seconds)
	if fresh:
		foe.world.sfx_at("quarry_mark", foe.centre(), 0.0)
	if Net.active() and foe.net_id >= 0:
		Net.world_fx(Net.Fx.QUARRY_MARK, foe.position, Vector3(seconds, foe.net_id, 0))


static func show_on(foe: Zombie, seconds: float) -> void:
	if foe == null or not is_instance_valid(foe) or not foe.is_alive():
		return
	var mark: QuarryMark = foe.get_node_or_null("QuarryMark")
	if mark == null:
		mark = QuarryMark.new()
		mark.name = "QuarryMark"
		mark.z = foe
		mark.top_level = true
		mark.left = seconds # (before it joins the tree: its first tick would free it otherwise)
		foe.add_child(mark)
	mark.left = seconds
	mark._age = 0.0
	mark._follow()


func _ready() -> void:
	_look = StandardMaterial3D.new()
	_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.vertex_color_use_as_albedo = true
	_look.no_depth_test = true
	_look.disable_fog = true
	_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	_look.render_priority = 2
	_sign = MeshInstance3D.new()
	_sign.mesh = sign_mesh()
	_sign.material_override = _look
	_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sign)
	_process(0.0)


static var _mesh: Mesh
## The hunt's sign, flat, facing +Z: a slash with a stag's antlers rising from it, a tine either side.
static func sign_mesh() -> Mesh:
	if _mesh:
		return _mesh
	var l := LowPoly.new()
	var c := COLOUR
	l.turned_box(Vector3(0, -0.12, 0), Vector3(0.36, 0.07, 0.01), c, Basis(Vector3.BACK, 0.35))
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * 0.04, -0.06, 0)
		var bend := Vector3(sx * 0.15, 0.08, 0)
		var tip := Vector3(sx * 0.2, 0.26, 0)
		l.prism(foot, bend, 0.035, 0.03, 4, c)
		l.prism(bend, tip, 0.03, 0.012, 4, c)
		l.prism(bend.lerp(tip, 0.4), bend.lerp(tip, 0.4) + Vector3(-sx * 0.09, 0.08, 0), 0.022, 0.008, 4, c)
		l.prism(foot.lerp(bend, 0.5), foot.lerp(bend, 0.5) + Vector3(sx * 0.11, 0.02, 0), 0.02, 0.008, 4, c)
	_mesh = l.commit()
	return _mesh


func _follow() -> void:
	if is_instance_valid(z):
		global_position = z.position + Vector3.UP * (z.height + ABOVE)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		var away := global_position - cam.global_position
		away.y = 0.0
		if away.length() > 0.01:
			global_basis = Basis.looking_at(away.normalized(), Vector3.UP)


func _process(delta: float) -> void:
	_age += delta
	left -= delta
	if not is_instance_valid(z) or not z.is_alive() or left <= 0.0:
		queue_free()
		return
	_follow()
	var pulse := 1.0 + 0.5 * (1.0 - smoothstep(0.0, 0.25, _age))
	var breathe := 1.0 + 0.06 * sin(_age * 5.0)
	_sign.scale = Vector3.ONE * SIZE / 0.42 * pulse * breathe
	_look.albedo_color = Color(1, 1, 1, 0.92 * clampf(left, 0.0, 1.0))
