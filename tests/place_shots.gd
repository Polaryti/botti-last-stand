extends Node
## A view of each place, taken from the map itself, for its picture (tools/place_pictures.py paints it: the loading
## screen, the game room, every card a map is chosen by). Two photographs of each: its colours, and how far away
## everything is. Args after --: output folder, then the places wanted.

## Where from, what at (heights over the ground there), how wide; and who stands in it: [kind, x, z] each.
## "light": how much of the night's own light, moonlight and mist. "abs": heights are the world's, not over the ground.
const VIEWS := {
	"village": {"from": [3.5, 4.2, 25], "at": [-6, 6.2, -24], "fov": 52, "cast": [["normal", 3, 5], ["normal", -5, 2], ["normal", 6, -6], ["normal", -2, -12], ["normal", 1, -18]]},
	"fort": {"from": [-50, 8, 21], "at": [0, 5.5, 0], "fov": 50, "cast": [["normal", -33, 2], ["normal", -38, 5], ["normal", -29, -1], ["normal", -41, 1], ["normal", -36, -4], ["normal", -43, 9], ["normal", -30, 4]]},
	"mists": {"from": [-23, 6, 26], "at": [2, 10, -4], "fov": 60, "cast": [["magic", -8, 12], ["beast", 4, 12], ["magic", -14, 2]]},
	"mesenlla": {"from": [44, 17, -42], "at": [0, 3, 0], "fov": 52, "cast": [["bear", 27, -20], ["mist_eagle", 14, -22]]},
	"bastion": {"from": [5, 22, -24], "at": [0, 11, -72], "fov": 60, "cast": [["magic", 1, -34], ["magic", -2, -37], ["beast", 3, -38]]},
	"vael": {"from": [-44, 13, -42], "at": [4, 1, 10], "fov": 56, "cast": [["drowned_sailor", -20, -14], ["drowned_sailor", -15, -18], ["barnacle_brute", -14, -9]]},
	"fontanova": {"from": [40, 9, 44], "at": [-4, 12, -30], "fov": 50, "cast": [["cult_worshipper", 22, 22], ["cult_guardian", 26, 18], ["cult_worshipper", 17, 19]]},
	"thalys": {"from": [-46, 17, -44], "at": [0, 1, 4], "fov": 48, "light": [0.85, 0.9, 0.3]},
	"selvaria": {"from": [3, 3.2, 33], "at": [-2, 9, -4], "fov": 60, "cast": [["white_hart", 8, 14, -1.2], ["selva_beater", -10, 10], ["selva_beater", -13, 5]]},
	"campanara": {"from": [-56, 24, -40], "at": [0, 21, 4], "fov": 54, "light": [1.3, 1.3, 0.3]},
	"astravale": {"from": [64, 26, 92], "at": [-6, 26, 0], "fov": 62, "light": [0.75, 0.8, 0.4], "abs": true},
	"gelmar": {"from": [-46, 23, 47], "at": [0, 5, 0], "fov": 56, "light": [1.4, 1.4, 0.3], "cast": [["jarl", -27, 34], ["draugr", -31, 31], ["draugr", -24, 37], ["draugr", -33, 27], ["draugr", -21, 40]], "wait": 90},
	"alhora": {"from": [0.5, 4.6, 23], "at": [0, 9.5, -40], "fov": 56, "light": [1.0, 1.0, 0.3], "cast": [["sandbound", -4, 11], ["sandbound", 3.5, 8], ["sandbound", 6, 0], ["sandbound", -5, -3]]},
	"rodamon": {"from": [31, 2, -101], "at": [-1, 1, -32], "fov": 56, "light": [2.4, 2.0, 0.3], "abs": true},
	"endins": {"from": [64, 14, -34], "at": [0, 37, 0], "fov": 80, "light": [1.1, 1.0, 0.3]},
	"tornada": {"from": [-52, 15, -80], "at": [6, 19, 14], "fov": 56, "light": [0.8, 0.85, 0.3], "faces": 24, "cast": [["hyena_grenadier", -33, -52], ["boar_bulwark", -37, -53], ["hyena_grenadier", -30, -49], ["ox_breacher", -33, -46], ["hyena_grenadier", -37, -48], ["weasel_sapper", -35, -57]]},
	"titella": {"from": [0.5, 3.4, 11.5], "at": [0, 6.4, -12], "fov": 66, "light": [1.6, 1.5, 0.3], "cast": [["nutcracker", 0, -10], ["harlequin", -5, -8.5], ["ballerina", 5, -8.5], ["nutcracker", -9, -13], ["nutcracker", 9, -13]]},
}
const DEPTH_FAR := 420.0

var _depth: MeshInstance3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	Game.quality_auto = false
	Game.quality = 2
	Game.apply_quality()
	Game.force_weather = Weather.Kind.CLEAR
	for place: String in args.slice(1):
		await _shoot(place, out)
	print("DONE")
	get_tree().quit()


func _shoot(place: String, out: String) -> void:
	var v: Dictionary = VIEWS[place]
	if OS.get_environment("VIEW") != "": # trying one out: {"from": [x,h,z], ...} as JSON
		var tried: Dictionary = JSON.parse_string(OS.get_environment("VIEW"))
		v = v.duplicate()
		v.merge(tried, true)
	Game.mode = Game.Mode.NIGHT
	Game.conquest = Game.CONQUEST_MAPS.has(place)
	if Game.conquest:
		Game.conquest_map = place
	elif Game.FORT_MAPS.has(place):
		Game.mode = Game.Mode.FORT
		Game.fort_map = place
	elif Game.PUPPET_MAPS.has(place):
		Net.host_game()
		Net.set_rules(Net.Rules.PUPPETS)
	else:
		Game.night_map = place
	var w := World.new()
	add_child(w)
	w.setup(Game.mode)
	for i in 20:
		await get_tree().process_frame
	w.director.running = false
	w.director.set_process(false)
	for z: Zombie in w.zombies.duplicate():
		z.release()
	var p := w.player
	p.set_physics_process(false)
	p.set_process(false)
	p.visible = false
	p.guard_left = 99999.0
	for g: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_begin > 0.0:
			g.visible = false # (what stands in for the rest from afar)
		g.visibility_range_end = 0.0
	for l: Label3D in w.find_children("*", "Label3D", true, false):
		l.pixel_size = 0.00001 # (they show themselves again)
	for lying: Pickup in w.pickups.duplicate():
		w.remove_pickup(lying)
	var light: Array = v.get("light", [1.8, 1.6, 0.3])
	w.shade_ambient = light[0]
	w.shade_moon = light[1]
	w.shade_fog = light[2]
	w.apply_shade()
	var cam := Camera3D.new()
	cam.fov = float(v.get("fov", 55.0))
	cam.far = 1200.0
	w.add_child(cam)
	cam.current = true
	cam.look_at_from_position(_over(w, v["from"], v), _over(w, v["at"], v))
	p.global_position = cam.global_position
	for one: Array in v.get("cast", []):
		var at := Vector3(float(one[1]), 0, float(one[2]))
		at.y = w.ground_at(at + Vector3.UP * 60.0)
		if w.spawn_zombie(str(one[0]), at):
			var z: Zombie = w.zombies.back()
			z.position = at
			z.rotation.y = atan2(cam.global_position.x - at.x, cam.global_position.z - at.z) + (float(one[3]) if one.size() > 3 else 0.0)
	if place == "tornada": # some of it lost, the hole open over it, and a tram going by
		var war := w.astra_war as TornadaWar
		war.set_physics_process(false)
		war.flagship.visible = false
		for i in TornadaLand.COUNT:
			w.faces.stand(i, TornadaFaces.THEIRS if int(v["faces"]) & (1 << i) else TornadaFaces.OURS)
		war.train.wide = 1.0
		war.train.open_ = 1.0
		war.trams.tick(9.0, func(i: int) -> bool: return i > 1)
	if place == "titella": # and whoever pulls the threads
		var master := PuppetModels.build("puppeteer")
		w.add_child(master)
		master.position = Vector3(0, 8.4, -6.6)
		master.scale = Vector3.ONE * 1.5
	for i in int(v.get("wait", 14)):
		await get_tree().process_frame
	for z: Zombie in w.zombies:
		z.set_physics_process(false)
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_colour.png" % [out, place])
	_show_depth(cam)
	w._env.tonemap_mode = Environment.TONE_MAPPER_LINEAR # (numbers, now, and not light)
	w._env.tonemap_exposure = 1.0
	w._env.adjustment_enabled = false
	w._env.glow_enabled = false
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_depth.png" % [out, place])
	print("SHOT ", place)
	w.queue_free()
	Net.leave()
	for i in 4:
		await get_tree().process_frame


func _over(w: World, at: Array, v: Dictionary) -> Vector3:
	var to := Vector3(float(at[0]), float(at[1]), float(at[2]))
	if not v.get("abs", false):
		to.y += w.ground_at(Vector3(to.x, 100.0, to.z))
	return to


## A pane over the camera that shows how far everything is: the square root of it, in two channels.
func _show_depth(cam: Camera3D) -> void:
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, depth_test_disabled, cull_disabled;\nuniform sampler2D deep : hint_depth_texture, filter_nearest;\nvoid vertex() { POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0); }\nvoid fragment() {\n\tfloat d = texture(deep, SCREEN_UV).x;\n\tvec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);\n\tfloat k = sqrt(clamp(-v.z / v.w / %.1f, 0.0, 1.0)) * 255.0;\n\tvec3 c = vec3(floor(k) / 255.0, fract(k), 0.0);\n\tALBEDO = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));\n}\n" % DEPTH_FAR
	var look := ShaderMaterial.new()
	look.shader = shader
	look.render_priority = 127
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = look
	mi.extra_cull_margin = 16000.0
	cam.add_child(mi)
	mi.position = Vector3(0, 0, -1)
