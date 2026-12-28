class_name Bench
extends Node
## Measures how fast this phone draws every map (Main.show_benchmark, opened by tapping the version on the
## title screen five times). It builds each map as a night plays it, with enemies about, and carries the
## eye along the map's paths at a run, counting every frame. Nothing is played: nothing is earned,
## recorded or sent, and the settings are put back. The last results are kept in user://benchmark.json.

const PLACES := ["village", "fort", "mists", "mesenlla", "bastion", "vael", "fontanova", "thalys", "selvaria", "campanara", "astravale", "gelmar", "alhora", "rodamon", "endins", "tornada"] # every map there is to play on
const SETTLE := 1.5 # seconds on each map before counting, while the first of everything is drawn
const SAMPLE := 10.0 # and the seconds counted
const PACE := 8.0 # metres a second along the path
const EYE := 1.65
const CROWD := 16 # enemies set about the path; the night brings its own besides
const FORTS := ["fort", "bastion", "thalys", "gelmar", "rodamon"]
const KINDS := {"vael": ["drowned_sailor", "brine_hound"], "mesenlla": ["normal", "clever", "child_of_woods"], "fontanova": ["cult_worshipper", "cult_guardian", "mutant_spider"],
	"thalys": ["cult_worshipper", "cult_guardian"], "selvaria": ["selva_beater", "selva_archer", "glowcap"], "campanara": ["cult_worshipper", "selva_beater", "bell_silencer"],
	"astravale": ["warden", "lumen", "prism"], "gelmar": ["legionary", "draugr", "frost_thrall"], "alhora": ["sandbound", "lamp_guard", "tile_scorpion"], "rodamon": ["drover", "bough_raider", "marrow_hound"], "endins": ["sleeper", "reaper", "roof_runner"],
	"tornada": ["hyena_grenadier", "boar_bulwark", "weasel_sapper"]}
const LEVELS := ["Low", "Medium", "High"]
const FILE := "user://benchmark.json"

signal stage(text: String)
signal finished(result: Dictionary)

var world: World
var stopped := false
var sample := SAMPLE # (tests take less)
var places: Array = PLACES
var _was := {}


## Runs through the maps at each of `levels` (0 to 2), and gives everything it measured.
func run(levels: Array) -> void:
	_was = {"quality": Game.quality, "auto": Game.quality_auto, "map": Game.night_map, "test": Game.test_map, "mode": Game.mode, "fort": Game.fort_map,
		"vsync": DisplayServer.window_get_vsync_mode()}
	Game.quality_auto = false # nothing steps the graphics down while it is being measured
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rows := []
	var n := 0
	for level: int in levels:
		Game.quality = level
		Game.apply_quality()
		Engine.max_fps = 0
		for place: String in places:
			n += 1
			stage.emit("%s, %s\n%d of %d" % [place_name(place), LEVELS[level], n, levels.size() * places.size()])
			await get_tree().process_frame
			await get_tree().process_frame
			if stopped:
				break
			rows.append(await _measure(place, level))
	_restore()
	var size := get_viewport().get_visible_rect().size
	var result := {"version": str(ProjectSettings.get_setting("application/config/version")), "phone": OS.get_model_name(),
		"system": "%s %s" % [OS.get_name(), OS.get_version()], "graphics": RenderingServer.get_video_adapter_name(),
		"screen": "%d x %d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y], "view": "%d x %d" % [size.x, size.y],
		"when": Time.get_datetime_string_from_system(false, true).left(16), "rows": rows, "whole": not stopped}
	if not rows.is_empty():
		var f := FileAccess.open(FILE, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(result))
	finished.emit(result)


func _measure(place: String, level: int) -> Dictionary:
	seed(7) # the same night every time
	Game.test_map = "res://maps/%s.tscn" % place
	Game.night_map = place
	Game.mode = Game.Mode.FORT if place in FORTS else Game.Mode.NIGHT
	if place in FORTS:
		Game.fort_map = place
	var t0 := Time.get_ticks_msec()
	world = World.new()
	add_child(world)
	world.setup(Game.mode)
	var load_ms := Time.get_ticks_msec() - t0
	world.director.elapsed = 240.0
	var p := world.player
	p.guard_left = 9999.0
	if world.astra_war: # past the flight, on the ground, with every bridge lit
		world.astra_war.phase = AstraWar.Phase.WAR
		p.aboard = -1
		p.canopy = false
		p.global_position = world.astra_war.standard_at(0) + Vector3.UP * 0.2
		for i: int in [0, 2, 4]:
			world.astra_war.owned[i] = true
		for bridge in world.light_bridges:
			bridge.set_lit(true, true)
	var eye := Camera3D.new()
	eye.fov = p.camera.fov
	eye.far = p.camera.far
	eye.near = p.camera.near
	add_child(eye)
	eye.make_current()
	var way := _way()
	for i in CROWD:
		var at: Vector3 = way[(i * 7 + 5) % way.size()]
		var kinds: Array = KINDS.get(place, ["normal", "clever"])
		world.spawn_zombie(kinds[i % kinds.size()], at)
	var frames := PackedFloat32Array()
	var draws := 0.0
	var faces := 0.0
	var work := 0.0
	var went := 0.0
	var t := 0.0
	var last := Time.get_ticks_usec()
	var look := Vector3.ZERO
	while t < SETTLE + sample and not stopped:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000000.0
		last = now
		t += dt
		went += minf(dt, 0.1) * PACE
		var at := _along(way, went)
		var ahead := _along(way, went + 7.0)
		if look == Vector3.ZERO or not look.is_finite():
			look = ahead
		look = look.lerp(ahead, minf(1.0, dt * 2.5))
		eye.position = at + Vector3.UP * EYE
		var to := Vector3(look.x, at.y + EYE - 0.3, look.z)
		if to.distance_to(eye.position) > 0.5:
			eye.look_at(to)
		p.global_position = at + Vector3.UP * 0.1 # enemies follow the eye, and the map's own rules with them
		p.velocity = Vector3.ZERO
		if t >= SETTLE:
			frames.append(dt * 1000.0)
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			faces += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			work += (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	eye.queue_free()
	world.queue_free()
	world = null
	await get_tree().process_frame
	await get_tree().process_frame
	return summary(place, level, load_ms, frames, draws, faces, work)


## Frame times (milliseconds) as what matters: the average rate, and the rate of the slowest hundredth.
static func summary(place: String, level: int, load_ms: int, frames: PackedFloat32Array, draws: float, faces: float, work: float) -> Dictionary:
	var n := maxi(frames.size(), 1)
	var total := 0.0
	for ms in frames:
		total += ms
	var sorted := frames.duplicate()
	sorted.sort()
	var slow := 0.0
	var worst := maxi(1, frames.size() / 100)
	for i in mini(worst, sorted.size()):
		slow += sorted[sorted.size() - 1 - i]
	return {"map": place, "level": level, "fps": snappedf(1000.0 * n / maxf(total, 0.001), 0.1), "low": snappedf(1000.0 * worst / maxf(slow, 0.001), 0.1),
		"game_ms": snappedf(work / n, 0.1), "draws": roundi(draws / n), "faces": roundi(faces / n), "load_s": snappedf(load_ms / 1000.0, 0.1)}


## A walk through the map: from the start, by its own paths, to one free place after another.
func _way() -> PackedVector3Array:
	var from := world.player.global_position
	var out := PackedVector3Array([from])
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var reach := minf(world.half_size * 0.7, 80.0)
	var length := 0.0
	var tries := 0
	while length < PACE * (SETTLE + sample) * 1.3 and tries < 60:
		tries += 1
		var to := Vector3(r.randf_range(-reach, reach), 0, r.randf_range(-reach, reach))
		if to.distance_to(Vector3(from.x, 0, from.z)) < 24.0 or not world.grid.is_free(world.grid.to_cell(to)):
			continue
		var leg := world.grid.route(from, to)
		if leg.size() < 2:
			continue
		for q in leg:
			q.y = world.ground_at(q)
			length += out[out.size() - 1].distance_to(q)
			out.append(q)
		from = leg[leg.size() - 1]
	return out


static func _along(way: PackedVector3Array, metres: float) -> Vector3:
	for i in way.size() - 1:
		var step := way[i].distance_to(way[i + 1])
		if metres <= step and step > 0.0:
			return way[i].lerp(way[i + 1], metres / step)
		metres -= step
	return way[way.size() - 1]


func _restore() -> void:
	Game.quality = _was["quality"]
	Game.quality_auto = _was["auto"]
	Game.night_map = _was["map"]
	Game.test_map = _was["test"]
	Game.mode = _was["mode"]
	Game.fort_map = _was["fort"]
	Game.apply_quality()
	DisplayServer.window_set_vsync_mode(_was["vsync"])
	randomize()


static func saved() -> Dictionary:
	if not FileAccess.file_exists(FILE):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return data if data is Dictionary and (data as Dictionary).get("rows") is Array else {}


static func place_name(place: String) -> String:
	return str({"astravale": "Astravale", "endins": "Endins", "tornada": "Tornada", "fort": "The Fort", "bastion": "Mist Bastion", "thalys": "Thalys", "gelmar": "Gelmar", "rodamon": "Rodamón"}.get(place, Game.MAPS.get(place, {}).get("name", place.capitalize())))


## The results as plain lines, to be sent to someone.
static func as_text(result: Dictionary) -> String:
	var lines := ["Botti's Last Stand %s, benchmark %s" % [result.get("version", "?"), result.get("when", "")],
		"%s, %s, %s, %s" % [result.get("phone", "?"), result.get("system", "?"), result.get("graphics", "?"), result.get("screen", "?")],
		"map, graphics: fps (slowest 1%), game ms, draws, triangles, load"]
	for row: Dictionary in result.get("rows", []):
		lines.append("%s, %s: %.0f (%.0f), %.1f, %d, %dk, %.1f s" % [place_name(row["map"]), LEVELS[int(row["level"])], row["fps"], row["low"], row["game_ms"], row["draws"], int(row["faces"]) / 1000, row["load_s"]])
	return "\n".join(lines)
