extends Node
## The faces of the Ferrals, for their icons (tools/beast_icons.py): each drawn large on nothing, from in front and a
## little to one side.  OUT=<folder> godot --path . res://tests/beast_portraits.tscn

## id -> [turned how far, eye height over the aim, distance, where it looks (forward of the body, height), move, its time]
const SHOTS := {
	"hyena_grenadier": [32.0, 0.05, 1.5, Vector2(0.45, 1.6), "m_howl", 0.07], "boar_bulwark": [-38.0, 0.0, 2.0, Vector2(0.6, 1.44), "", 0.0],
	"hare_marksman": [48.0, 0.0, 1.6, Vector2(0.2, 1.8), "m_cast", 0.6], "badger_engineer": [30.0, 0.0, 1.45, Vector2(0.4, 1.36), "", 0.0],
	"weasel_sapper": [34.0, 0.0, 1.35, Vector2(0.3, 0.5), "", 0.0], "ox_breacher": [24.0, -0.4, 3.0, Vector2(0.75, 2.28), "", 0.0],
	"wolf_reaver": [32.0, 0.0, 1.55, Vector2(0.5, 1.68), "", 0.0], "iron_rook": [34.0, 0.2, 1.5, Vector2(0.3, 0.5), "", 0.0],
	"land_crawler": [32.0, 0.6, 7.6, Vector2(0.6, 1.5), "", 0.0], "quartermistress": [-26.0, 0.0, 3.2, Vector2(0.9, 3.1), "", 0.0],
	"marshal_karrag": [28.0, -0.3, 5.4, Vector2(1.5, 4.25), "", 0.0]}


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(640, 640)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.9)
	env.environment.ambient_light_energy = 1.3
	view.add_child(env)
	for turn: Array in [[Vector3(-38, 30, 0), Color(1.0, 0.88, 0.72), 2.4], [Vector3(-10, -140, 0), Color(1.0, 0.5, 0.25), 1.6]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = turn[0]
		sun.light_color = turn[1]
		sun.light_energy = turn[2]
		view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 34.0
	view.add_child(cam)
	for id: String in SHOTS:
		var s: Array = SHOTS[id]
		var root := FerralModels.build(id)
		view.add_child(root)
		for n in 50:
			var rig := FerralModels.rig_of(root)
			rig._count = 59
			FerralModels.drive(root, id, s[4], s[4] == "m_roar", s[5], 0.4, 0.0, 0.03)
		var aim := Vector3(0, (s[3] as Vector2).y, (s[3] as Vector2).x)
		cam.look_at_from_position(aim + Basis(Vector3.UP, deg_to_rad(s[0])) * Vector3(0, s[1], s[2]), aim)
		for n in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), id])
		root.queue_free()
		await get_tree().process_frame
	get_tree().quit()
