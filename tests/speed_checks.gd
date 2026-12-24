extends RefCounted
## What keeps the game quick (DEC-056, LL-127 to LL-132): that nothing slow has crept back into the middle of a match,
## and that what is kept or worked out elsewhere is the same as what it stands for. Run by tests/dev_features.gd.

var t: Node


func _init(suite: Node) -> void:
	t = suite


func run() -> void:
	var was := [Game.night_map, Game.fort_map, Game.mode, Game.player_class]
	Game.player_class = "infantry"
	_sounds()
	await _files()
	await _ways()
	await _screen()
	await _riders()
	await _kept_maps()
	Game.night_map = was[0]
	Game.fort_map = was[1]
	Game.mode = was[2]
	Game.player_class = was[3]


func world(map: String, mode: int) -> World:
	Game.mode = mode
	Game.night_map = map if mode == Game.Mode.NIGHT else "village"
	Game.fort_map = map if mode == Game.Mode.FORT else "fort"
	var space := SubViewport.new()
	space.own_world_3d = true
	t.add_child(space)
	var w := World.new()
	space.add_child(w)
	w.setup(mode)
	w.player.guard_left = 99999.0
	w.player.set_physics_process(false)
	return w


## Effects start at once: from the pack, never an Ogg, and the pack is that of the sounds there are.
func _sounds() -> void:
	var pack := load(SoundPack.FILE) as SoundPack
	var old := pack.stale()
	t.check(old.is_empty(), "every sound is packed, and from the file there is now (python3 tools/pack_sounds.py): %s" % ", ".join(old.slice(0, 6)))
	var slow := Sfx._streams.keys().filter(func(n: String) -> bool: return Sfx._streams[n] is AudioStreamOggVorbis)
	t.check(slow.is_empty() and Sfx._streams.size() >= 600, "no effect has to be unpacked as it is played (%d of them): %s" % [Sfx._streams.size(), ", ".join(slow)])
	var began := Time.get_ticks_usec()
	for i in 200:
		(Sfx._streams["hit_a"] as AudioStream).instantiate_playback()
	t.check((Time.get_ticks_usec() - began) / 200.0 < 100.0, "to start one takes %.1f µs (an Ogg took some 800)" % ((Time.get_ticks_usec() - began) / 200.0))
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	t.check(presets.count("assets/sounds/*.ogg") == 2, "and the originals stay out of the phone's build, on Android and iOS")
	var direct := []
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and file != "sound_pack.gd" and "assets/sounds/" in FileAccess.get_file_as_string("res://scripts/" + file):
			direct.append(file)
	t.check(direct.is_empty(), "so nothing but the pack may ask for them: %s" % ", ".join(direct))


## Small files are written beside the game, the last word standing.
func _files() -> void:
	var path := "user://quiet.txt"
	for i in 20:
		QuietFile.write(path, "line %d" % i)
	QuietFile.finish()
	t.check(FileAccess.get_file_as_string(path) == "line 19" and not FileAccess.file_exists(path + ".tmp"), "a file written twenty times over holds the last")
	QuietFile.write(path, "later")
	for i in 200:
		QuietFile.tick()
		if FileAccess.get_file_as_string(path) == "later":
			break
		await t.get_tree().process_frame
	t.check(FileAccess.get_file_as_string(path) == "later", "and it is written while the frames go by")
	DirAccess.remove_absolute(path)
	var coins := Game.doubloons
	Game.doubloons = coins + 7
	Game.save_soon()
	Game.doubloons = 0
	Game.load_settings()
	t.check(Game.doubloons == coins + 7, "what a chest gave in the middle of a match is saved")
	Game.doubloons = coins
	Game.save_settings()


## A way asked for on the other thread is the way one gets on this one, also while the ground changes.
func _ways() -> void:
	var w := world("fontanova", Game.Mode.NIGHT)
	var g := w.grid
	var asks := []
	seed(11)
	while asks.size() < 60:
		var a := Vector3(randf_range(-70, 70), 0, randf_range(-70, 70))
		if g.is_free(g.to_cell(a)):
			asks.append([a, Vector3(randf_range(-70, 70), 0, randf_range(-70, 70)), asks.size() % 2 == 0])
	var want := asks.map(func(q: Array) -> PackedVector3Array: return g.path(q[0], q[1]) if q[2] else g.route(q[0], q[1]))
	var got := {}
	PathGrid.at_once = false
	for i in asks.size():
		g.ask(asks[i][0], asks[i][1], asks[i][2], func(way: PackedVector3Array) -> void: got[i] = way)
	t.check(got.is_empty(), "whoever asks the way goes on without it")
	for i in 4000:
		if got.size() == asks.size():
			break
		await t.get_tree().physics_frame
	var same := range(asks.size()).filter(func(i: int) -> bool: return got.get(i) == want[i]).size()
	t.check(same == asks.size(), "and is told, a little later, the same as it would have been on the spot (%d of %d)" % [same, asks.size()])
	var spot := g.nearest_free(g.to_cell(Vector3.ZERO))
	for i in 40:
		g.ask(asks[i][0], asks[i][1], true, func(_way: PackedVector3Array) -> void: pass)
		g.shut(spot, i % 2 == 0)
	g.shut(spot, false)
	t.check(g.is_free(spot), "the ground may change while a way is looked for")
	var z := _walker(w)
	z._ask_way(z.position + Vector3(20, 0, 0), true)
	z._clear_goal()
	for i in 200:
		await t.get_tree().physics_frame
	t.check(z._path.is_empty(), "and a way no longer wanted is not taken")
	w.get_parent().queue_free() # (with ways still being looked for, or not)
	g.ask(asks[0][0], asks[0][1], true, func(_way: PackedVector3Array) -> void: pass)
	g.close()
	PathGrid.at_once = true
	await t.frames(2)


func _walker(w: World) -> Zombie:
	var at := w.grid.to_world(w.grid.nearest_free(w.grid.to_cell(w.player.global_position + Vector3(12, 0, 0))))
	w.spawn_zombie("cult_worshipper", at)
	var z: Zombie = w.zombies.back()
	z.set_physics_process(false)
	return z


## The overlay is not drawn whole sixty times a second, and still says at once what matters.
func _screen() -> void:
	var w := world("village", Game.Mode.NIGHT)
	var hud := Hud.new()
	hud.size = Vector2(1280, 576)
	hud.player = w.player
	hud.director = w.director
	w.get_parent().add_child(hud)
	for i in 2000: # (its land is painted on another thread)
		if MapPanel.ready_now(MapPanel.bake_of(w)):
			break
		await t.get_tree().process_frame
	await _drawn(3)
	var drawn := {"panel": 0, "live": 0, "land": 0}
	hud._panel.draw.connect(func() -> void: drawn["panel"] += 1)
	hud.draw.connect(func() -> void: drawn["live"] += 1)
	hud.minimap._land.draw.connect(func() -> void: drawn["land"] += 1)
	for i in 60:
		hud._process(1.0 / 60.0)
		hud.minimap._process(1.0 / 60.0)
		await t.get_tree().process_frame
	t.check(drawn["panel"] >= 8 and drawn["panel"] <= 34, "in a second the panels are drawn %d times, not 60" % drawn["panel"])
	t.check(drawn["land"] >= 2 and drawn["land"] <= 12, "and the minimap's land %d" % drawn["land"])
	hud._panel_left = 5.0
	hud._panel_marks = [] # (nothing due)
	hud._process(0.001)
	await _drawn(2)
	hud._panel_left = 5.0
	drawn["panel"] = 0
	hud._process(0.001)
	await _drawn(1)
	var idle: int = drawn["panel"]
	w.player.hp -= 9.0
	hud._process(0.001)
	await _drawn(1)
	t.check(idle == 0 and drawn["panel"] >= 1, "a blow shows on the health at once (%d, %d)" % [idle, drawn["panel"]])
	var gone := hud.minimap._land_view
	w.player.global_position += Vector3(40, 0, 0)
	hud.minimap._redraw = 0.0
	hud.minimap._process(0.04)
	await _drawn(2)
	t.check(hud.minimap._land_view != gone and hud.minimap._land_view.encloses(hud.minimap._view), "and the minimap's land follows you before its edge shows")
	w.get_parent().queue_free()
	await t.frames(2)


func _drawn(frames: int) -> void:
	for i in frames:
		await t.get_tree().process_frame


## Whoever rides has a mount before the night begins.
func _riders() -> void:
	var w := world("gelmar", Game.Mode.FORT)
	var riders: Array = (w._pools["steppe_rider"] as Array) + (w._pools["steppe_khan"] as Array)
	t.check(riders.size() > 6 and riders.all(func(z: Zombie) -> bool: return z.has_mount()), "Gelmar's %d Horse Lords have their ponies before they ride" % riders.size())
	w.get_parent().queue_free()
	await t.frames(2)
	w = world("mesenlla", Game.Mode.NIGHT)
	var walkers: Array = w._pools["woods_child"]
	t.check(walkers.filter(func(z: Zombie) -> bool: return z.has_mount()).size() == World.MOUNTS_READY and (walkers[0] as Zombie).has_mount(), "and the Valleys' cavalry its bears")
	w.spawn_zombie("child_of_woods", w.player.global_position + Vector3(9, 0, 0))
	t.check(not (w.zombies.back() as Zombie).has_mount(), "one on foot takes none of those")
	w.spawn_zombie("woodland_cavalry", w.player.global_position + Vector3(12, 0, 0))
	var rider: Zombie = w.zombies.back()
	t.check(rider.has_mount() and rider._mounted, "and one who rides does")
	rider.release()
	t.check((w._pools["woods_child"] as Array)[0] == rider, "and waits at the front again when it falls")
	w.get_parent().queue_free()
	await t.frames(2)


## A map kept on the phone is the map: its land, its ground, its plants and what they wear. A broken file is no harm.
func _kept_maps() -> void:
	var was_on := MapStore.on
	for map: String in ["fontanova", "mists"]:
		_forget(map)
		MapStore.on = false
		var plain := await _measured(map)
		MapStore.on = true
		_forget(map)
		var first := await _measured(map)
		var kept := MapStore._name
		_forget(map)
		var second := await _measured(map)
		t.check(FileAccess.file_exists(MapStore.FOLDER + kept + ".res") and first == plain and second == plain, "%s read from the phone is as it was made: %s, %s" % [map, plain, second])
		_forget(map)
		var f := FileAccess.open(MapStore.FOLDER + kept + ".res", FileAccess.WRITE)
		f.store_string("RSRC broken")
		f.close()
		MapStore._note(kept)
		var third := await _measured(map)
		t.check(third == plain, "and one the game closed over is thrown away and made again")
	for file in DirAccess.get_files_at(MapStore.FOLDER):
		DirAccess.remove_absolute(MapStore.FOLDER + file)
	MapStore.on = was_on
	MapStore._books.clear()


func _forget(map: String) -> void:
	MapStore._books.clear()
	World._lands.erase("res://maps/%s.tscn" % map)
	FontaFlora.forget_planting()


func _measured(map: String) -> Dictionary:
	seed(21)
	var w := world(map, Game.Mode.NIGHT)
	var corners := 0
	var looks := {}
	for n: Node in w.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).mesh as ArrayMesh
		if m:
			for s in m.get_surface_count():
				corners += m.surface_get_array_len(s)
				if m.surface_get_material(s) in MapStore._looks():
					looks[m.surface_get_material(s)] = true
	var open := 0
	for c in w.terrain.open_cells():
		open += c
	var out := {"land": w.terrain.signature(), "corners": corners, "looks": looks.size(), "open": open, "tones": hash(w.terrain.tones)}
	w.get_parent().queue_free()
	await t.frames(2)
	return out
