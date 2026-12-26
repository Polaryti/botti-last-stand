class_name RoomCrew
extends SubViewportContainer
## Everyone in the game room, side by side on one small stage: each in the class they have picked, its weapon in hand.
## One stage for the four of them (a stage each would cost a phone four). Seen flat, so that a place on it is a place on
## the screen: figure n stands in the middle of its quarter.

const TALL := 2.62 # metres from the stage's foot to its top
const WAITS := Color(0.5, 0.58, 0.72, 0.13)

var _view := SubViewport.new()
var _stage := UpgradeShowcase.new() # (its people: a class's body with its weapon in its hand)
var _camera := Camera3D.new()
var _key := DirectionalLight3D.new()
var _rim := DirectionalLight3D.new()
var _env := Environment.new()
var _who: Array = ["", "", "", ""]
var _figures: Array = [null, null, null, null]
var _blank: Array = []
var places := 4


func _init(count := 4) -> void:
	places = count
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	add_child(_view)
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0, 0, 0, 0)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.86, 0.86, 0.92)
	_env.ambient_light_energy = 0.62
	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	_view.add_child(world_env)
	_key.rotation_degrees = Vector3(-38, 32, 0)
	_key.light_energy = 1.05
	_view.add_child(_key)
	_rim.rotation_degrees = Vector3(-24, 200, 0)
	_rim.light_energy = 0.9
	_view.add_child(_rim)
	_stage.set_process(false)
	_view.add_child(_stage)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = TALL
	_camera.position = Vector3(0, TALL * 0.5 - 0.1, 8.0)
	_view.add_child(_camera)
	resized.connect(_place)


func _ready() -> void:
	_camera.current = true
	_place()


## Metres across a quarter of the stage.
func _step() -> float:
	return TALL * maxf(size.x, 1.0) / maxf(size.y, 1.0) / places


func _place() -> void:
	for i in places:
		var x := (i + 0.5 - places * 0.5) * _step()
		if _figures[i] != null:
			(_figures[i]["holder"] as Node3D).position = Vector3(x, 0, 0)
		if i < _blank.size():
			(_blank[i] as Node3D).position = Vector3(x, 0, 0)


## The light of the place they are going to.
func light(tone: Color) -> void:
	_rim.light_color = tone.lerp(Color.WHITE, 0.25)
	_env.ambient_light_color = Color(0.84, 0.86, 0.94).lerp(tone, 0.22)


## `who`: a class for each place, "" for an empty one.
func show_crew(who: Array) -> void:
	for i in places:
		var id: String = who[i] if i < who.size() else ""
		if id == _who[i] and (_figures[i] != null or id == ""):
			continue
		_who[i] = id
		if _figures[i] != null:
			(_figures[i]["holder"] as Node3D).queue_free()
			_figures[i] = null
		if id != "":
			_figures[i] = _stand(id)
	while _blank.size() < places:
		_blank.append(_nobody())
	for i in places:
		(_blank[i] as Node3D).visible = _who[i] == ""
	_place()


func _stand(id: String) -> Dictionary:
	var weapon: String = Game.workshop.frame if id == Magitech.ID else str(ClassDefs.ALL[id]["weapon"])
	var p := _stage._make_person(id, weapon)
	var holder: Node3D = p["holder"]
	holder.rotation.y = PI - 0.22 # its face to us, turned a little
	holder.scale = Vector3.ONE * 1.12
	var pop := holder.create_tween()
	holder.position.y = 0.0
	pop.tween_property(holder, "scale", Vector3.ONE * 1.12, 0.22).from(Vector3.ONE * 0.92).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var shade := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.52
	disc.bottom_radius = 0.52
	disc.height = 0.01
	disc.radial_segments = 24
	shade.mesh = disc
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0, 0, 0, 0.45)
	shade.material_override = dark
	holder.add_child(shade)
	return p


## Where nobody stands yet: the shape of somebody.
func _nobody() -> Node3D:
	var root := Node3D.new()
	_stage.add_child(root)
	var l := LowPoly.new()
	l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.95, 0), 0.3, 0.36, 10, Color.WHITE)
	l.prism(Vector3(0, 0.95, 0), Vector3(0, 1.1, 0), 0.36, 0.2, 10, Color.WHITE)
	l.ovoid(Vector3(0, 1.5, 0), Vector3(0.44, 0.44, 0.4), Color.WHITE, Color.WHITE, 8, 12)
	var mi := MeshInstance3D.new()
	mi.mesh = l.commit()
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	haze.albedo_color = WAITS
	mi.material_override = haze
	root.add_child(mi)
	return root
