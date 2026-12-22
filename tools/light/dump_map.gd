extends Node
## Writes what stands on a map, as triangles, for tools/light/bake.c, and then keeps what it baked as
## the map's LightBake. Run by tools/bake_light.py:  -- dump|keep <map file> <folder>

const PIXELS := 4.0 # of the ground's picture to a metre, up to
const MOST := 1280 # pixels a side


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var file: String = args[1]
	Game.quality_auto = false
	Game.quality = 2
	Game.mode = LightBake.mode_of(file)
	Game.fort_map = file.get_file().get_basename()
	Game.test_map = file
	var w := World.new()
	add_child(w)
	w.setup(Game.mode)
	var half := w.terrain.half_extent
	var side := mini(MOST, int(half * 2 * PIXELS))
	var volume_side := half * 2
	if args[0] == "dump":
		var points := PackedVector3Array()
		for n in w.find_children("*", "GeometryInstance3D", true, false):
			if n.get_parent() != w or not (n as GeometryInstance3D).visible or n.get_script() != null:
				continue
			_gather(n as GeometryInstance3D, points, float(half) + 40.0)
		var out := FileAccess.open(args[2] + "/in.bin", FileAccess.WRITE)
		for v: int in [half, w.terrain.vertices_per_side, side, volume_side, LightBake.LAYERS, points.size() / 3]:
			out.store_32(v)
		var moon := Basis.from_euler(Vector3(deg_to_rad(-48.0), deg_to_rad(-32.0), 0.0)).z
		for v: float in [moon.x, moon.y, moon.z, LightBake.TOP]:
			out.store_float(v)
		out.store_buffer(w.terrain.visual.to_byte_array())
		out.store_buffer(points.to_byte_array())
		out.close()
		print("DUMPED %s: half %d, %d triangles, picture %d" % [file.get_file(), half, points.size() / 3, side])
	else:
		var made := FileAccess.get_file_as_bytes(args[2] + "/out.bin")
		# 48 steps of light are plenty, blended between, and pack to a third of the size.
		for i in made.size():
			made[i] = roundi(roundi(made[i] / 255.0 * 48.0) / 48.0 * 255.0)
		var bake := LightBake.new()
		bake.half = half
		bake.stamp = LightBake.stamp_of(w)
		var cut := side * side * 2
		bake.ground = Image.create_from_data(side, side, false, Image.FORMAT_RG8, made.slice(0, cut))
		bake.volume_side = volume_side
		bake.volume = made.slice(cut)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LightBake.FOLDER))
		var err := ResourceSaver.save(bake, LightBake.path_of(file), ResourceSaver.FLAG_COMPRESS)
		print("KEPT %s: %s, %d kB" % [LightBake.path_of(file), error_string(err), FileAccess.get_file_as_bytes(LightBake.path_of(file)).size() / 1024])
	get_tree().quit()


## The triangles of a thing that throws a shadow: solid, and there on every phone.
func _gather(g: GeometryInstance3D, out: PackedVector3Array, reach: float) -> void:
	if g.visibility_range_begin > 0.0:
		return # the far version of trees already counted
	var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else (g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh else null
	if mesh == null or g is MultiMeshInstance3D and g.visibility_range_end > 0.0 and g.visibility_range_end < 50.0:
		return # tufts of grass
	for s in mesh.get_surface_count():
		var mat: Material = g.material_override if g.material_override else mesh.surface_get_material(s)
		if mat is BaseMaterial3D:
			var m := mat as BaseMaterial3D
			if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or m.disable_fog or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
		elif mat is ShaderMaterial:
			if not (mat as ShaderMaterial).shader.resource_path.get_file().get_basename() in ["still", "ground", "flora_sway"]:
				continue
		else:
			continue
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if a[Mesh.ARRAY_INDEX] != null and not (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			var all := PackedVector3Array()
			for i: int in a[Mesh.ARRAY_INDEX]:
				all.append(v[i])
			v = all
		var places: Array[Transform3D] = []
		if g is MultiMeshInstance3D:
			for at: Transform3D in g.get_meta(Models.PLACES, []):
				places.append(g.global_transform * at)
		else:
			places.append(g.global_transform)
		for at in places:
			if absf(at.origin.x) > reach or absf(at.origin.z) > reach:
				continue
			out.append_array(at * v)
