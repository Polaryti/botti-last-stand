class_name ModelView
extends SubViewportContainer
## A small stage with something slowly turning on it, for the Store and the Armory. It has its own
## little world, lit its own way, so it looks the same whatever is behind it.

const TURN_SPEED := 0.7

var _stage: Node3D
var _spin: Node3D
var _camera: Camera3D
var _anim: AnimationPlayer
var turning := true ## a demonstration with a direction to it is shown from one side, not turned


func _init(size_wanted: Vector2) -> void:
	custom_minimum_size = size_wanted
	stretch = true
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X # (safe on Android only without a scale, a glow or a grade: LL-110)
	view.size = Vector2i(size_wanted)
	add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.86, 0.8)
	env.ambient_light_energy = 0.75
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	view.add_child(world_env)
	_stage = Node3D.new()
	view.add_child(_stage)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-40, 35, 0)
	lamp.light_energy = 1.1
	_stage.add_child(lamp)
	_camera = Camera3D.new()
	_camera.fov = 32.0
	_stage.add_child(_camera)
	_camera.current = true


func _process(delta: float) -> void:
	if _spin and turning and is_visible_in_tree():
		_spin.rotation.y += delta * TURN_SPEED


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _stage:
		# Hiding a CanvasItem does not pause AnimationPlayer in its separate 3D world.
		_stage.process_mode = Node.PROCESS_MODE_INHERIT if is_visible_in_tree() else Node.PROCESS_MODE_DISABLED


func _begin(height: float) -> Node3D:
	if _spin:
		_spin.queue_free()
	_anim = null
	turning = true
	_spin = Node3D.new()
	_stage.add_child(_spin)
	# The camera's angle is measured upward, so a narrow stage has to stand further back.
	var narrow := maxf(1.0, custom_minimum_size.y / maxf(custom_minimum_size.x, 1.0))
	var distance := height / (2.0 * tan(deg_to_rad(_camera.fov * 0.5))) * 1.35 * narrow
	_camera.position = Vector3(0, height * 0.55, distance)
	_camera.rotation = Vector3.ZERO
	return _spin


## A class: its body, standing and breathing.
func show_class(id: String) -> void:
	var root := _begin(2.0)
	var model: String = Avatar.MODELS.get(id, "clever")
	var body: Node3D = (load("res://assets/characters/%s.glb" % model) as PackedScene).instantiate()
	root.add_child(body)
	var top := 0.0
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var part := mi as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top = maxf(top, part.get_aabb().end.y)
	body.scale = Vector3.ONE * 1.8 / float(Zombie.BODY_TOP.get(model, maxf(top, 0.5)))
	ClassDefs.dress(body, id)
	var players := body.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		_anim = players[0]
		if _anim.has_animation("Idle"):
			_anim.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			_anim.play("Idle")


## A Magitechian's weapon in what it has become (MagitechForms), as large as its stage allows.
func show_form(frame: String, evo: String) -> void:
	var weapon := MeshInstance3D.new()
	weapon.mesh = WeaponDefs.mesh(frame)
	MagitechLook.arm(weapon, frame, [], 1, evo)
	var all := weapon.mesh.get_aabb()
	for m: Mesh in MagitechForms.meshes(evo):
		all = all.merge(m.get_aabb())
	var root := _begin(all.size.length())
	root.add_child(weapon)
	weapon.position = -all.get_center()
	_camera.fov = 26.0
	_camera.position = Vector3(0, all.size.length() * 0.42, maxf(all.size.length() * 1.75, 0.6))
	_camera.look_at_from_position(_camera.position, Vector3.ZERO)
	# What is wide shows its face first, and what is long its side.
	root.rotation.y = 0.45 if frame in ["storm_harp", "thunder_gauntlet", "burning_lens", "disc_thrower"] else 0.95


func show_pet(id: String) -> void:
	var root := _begin(1.5)
	var demonstration := UpgradePreview.new()
	root.add_child(demonstration)
	demonstration.configure(id)


func show_item(id: String) -> void:
	var d: Dictionary = ShopDefs.ITEMS[id]
	if d.get("pet", false):
		show_pet(id)
		return
	if UpgradeShowcase.shows(id):
		_show_scene(id, d.get("section", "") != "cosmetics")
		return
	show_class(d["class"])
	_camera.position *= 1.16
	var body := _spin.get_child(0) as Node3D
	var demonstration := UpgradePreview.new()
	_spin.add_child(demonstration)
	demonstration.configure(id, body)
	if id == "rain_of_arrows":
		_camera.position *= 1.35


## A class in the saddle: on its horse, or on the White Stag. What the Armory shows when you try a look on.
func show_mount(stag: bool) -> void:
	_show_scene("stag_steed" if stag else "mount_horse", false)


## One of UpgradeShowcase's scenes. `still`: seen from its own side rather than turning.
func _show_scene(id: String, still: bool) -> void:
	var root := _begin(UpgradeShowcase.stage_height(id))
	turning = not still
	# Looking down on it a little, aimed at the same middle.
	var tilt := UpgradeShowcase.camera_tilt(id)
	var aim := Vector3(0, _camera.position.y * 0.85, 0)
	var back := _camera.position - aim
	_camera.position = aim + Vector3(0, back.z * sin(tilt), back.z * cos(tilt))
	_camera.rotation.x = -tilt
	var scene := UpgradeShowcase.new()
	root.add_child(scene)
	scene.configure(id)
