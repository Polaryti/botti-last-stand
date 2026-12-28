extends SceneTree
## Makes the game's meshes of what tools/sculpt_beasts.py worked out: one ArrayMesh to a body (its hide and
## iron, then what glows), with its bones in its meta and coarser copies of itself for far off.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://assets/beasts")
	for id in args.slice(1):
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [args[0], id]))
		var f := FileAccess.open("%s/%s.bin" % [args[0], id], FileAccess.READ)
		var im := ImporterMesh.new()
		var far := ImporterMesh.new() # the whole of it again with a third of the points, for beyond a few metres
		for s: Dictionary in info.surfaces:
			var n := int(s.verts)
			var pos := _v3(f, n)
			var nor := _v3(f, n)
			var col := _v3(f, n)
			var mat := f.get_buffer(n * 4).to_float32_array()
			var bones := f.get_buffer(n * 16).to_int32_array()
			var weights := f.get_buffer(n * 16).to_float32_array()
			var index := f.get_buffer(int(s.tris) * 12).to_int32_array()
			for t in range(0, index.size(), 3): # Godot's faces turn the other way
				var x := index[t + 1]
				index[t + 1] = index[t + 2]
				index[t + 2] = x
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			var c := PackedColorArray()
			var c0 := PackedFloat32Array()
			var c1 := PackedByteArray()
			c.resize(n)
			c0.resize(n * 4)
			c1.resize(n * 4)
			for i in n:
				c[i] = Color(col[i].x, col[i].y, col[i].z, 1.0)
				c0[i * 4] = pos[i].x
				c0[i * 4 + 1] = pos[i].y
				c0[i * 4 + 2] = pos[i].z
				c0[i * 4 + 3] = mat[i]
				c1.encode_s8(i * 4, int(nor[i].x * 127.0))
				c1.encode_s8(i * 4 + 1, int(nor[i].y * 127.0))
				c1.encode_s8(i * 4 + 2, int(nor[i].z * 127.0))
			a[Mesh.ARRAY_VERTEX] = pos
			a[Mesh.ARRAY_NORMAL] = nor
			a[Mesh.ARRAY_COLOR] = c
			a[Mesh.ARRAY_BONES] = bones
			a[Mesh.ARRAY_WEIGHTS] = weights
			a[Mesh.ARRAY_INDEX] = index
			var flags := 0
			if not s.glow:
				a[Mesh.ARRAY_CUSTOM0] = c0
				a[Mesh.ARRAY_CUSTOM1] = c1
				flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
			var one := ImporterMesh.new()
			one.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", flags)
			one.generate_lods(50.0, 60.0, [])
			var few := index
			for l in one.get_surface_lod_count(0):
				few = one.get_surface_lod_indices(0, l)
				if few.size() / 3 < 2600:
					break
			far.add_surface(Mesh.PRIMITIVE_TRIANGLES, _only(a, few), [], {}, null, "glow" if s.glow else "body", flags)
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "glow" if s.glow else "body", flags)
		im.generate_lods(50.0, 60.0, [])
		far.generate_lods(50.0, 60.0, [])
		var small := far.get_mesh()
		ResourceSaver.save(small, "res://assets/beasts/%s_far.res" % id, ResourceSaver.FLAG_COMPRESS)
		var mesh := im.get_mesh()
		var at := PackedVector3Array()
		for p: Array in info.at:
			at.append(Vector3(p[0], p[1], p[2]))
		mesh.set_meta("bones", PackedStringArray(info.bones))
		mesh.set_meta("parents", PackedInt32Array(info.parents))
		mesh.set_meta("at", at)
		for key: String in info.meta:
			mesh.set_meta(key, info.meta[key])
		var err := ResourceSaver.save(mesh, "res://assets/beasts/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
		var lods := []
		for l in im.get_surface_lod_count(0):
			lods.append(im.get_surface_lod_indices(0, l).size() / 3)
		print("BEAST %s far: %d points, %d faces" % [id, small.surface_get_array_len(0), small.surface_get_array_index_len(0) / 3])
		print("BEAST %s: %s, %d KB, lods %s" % [id, error_string(err), FileAccess.get_file_as_bytes("res://assets/beasts/%s.res" % id).size() / 1024, lods])
	quit()


func _v3(f: FileAccess, n: int) -> PackedVector3Array:
	return f.get_buffer(n * 12).to_vector3_array()


## The arrays with only the points these faces use, and those faces.
func _only(a: Array, faces: PackedInt32Array) -> Array:
	var to := {}
	var kept := PackedInt32Array()
	var index := PackedInt32Array()
	for i in faces:
		if not to.has(i):
			to[i] = kept.size()
			kept.append(i)
		index.append(to[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var each: int = a[k].size() / a[Mesh.ARRAY_VERTEX].size()
		var some: Variant = a[k].duplicate()
		some.clear()
		for i in kept:
			for j in each:
				some.append(a[k][i * each + j])
		out[k] = some
	out[Mesh.ARRAY_INDEX] = index
	return out
