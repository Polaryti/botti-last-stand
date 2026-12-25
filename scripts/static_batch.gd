class_name StaticBatch
## What stands still on a map, merged: a map is built of hundreds of pieces, each a draw call, most of
## them in the same look. As the map is finished (World.setup) those of a square of the land, a look and
## a size become one mesh. Left alone: whatever something will move, hide or recolour later (anything a
## script holds, however deep, or that was given a name), glowing and see-through things, and shaders
## that read a piece's own shape. Merged walls and props wear still.gdshader, which reads the map's
## baked light (LightBake).

const CELL := 48.0 # metres; cut smaller where many lamps are, since only eight lights reach one thing (_split)
const SMALL := 6.0 # metres: things smaller than this are not drawn from far off
const SMALL_SIGHT := [[22.0, 45.0, 90.0], [30.0, 60.0, 130.0], [42.0, 80.0, 180.0]] # by Game.quality: metres for each metre it measures, the least, the most
const MOST_LAMPS := 6 # of the eight: the rest are left for what players carry and set alight
const TILL := &"till" # on a thing to be merged: how far off it is drawn, whatever its size
const TONE := &"tone" # on a thing to be merged: a colour over its own
const STILL := 8 # the render layer of buildings and plants, whose lamplight is baked (LightBake)
const GROUND := 4 # the render layer the land is on: torches leave it alone (MapBuilder._warm_ground)
const HUGE := 40.0 # and bigger than this are left whole

static var _looks := {} # a material -> [the look it is drawn with once merged, its colour, whether it uses vertex colours]
static var _still: ShaderMaterial
static var _clear: ShaderMaterial
static var _tones := {}
static var _palettes := {} # a texture -> its picture, to take each corner's colour from


## Merges the children of `under` (the world itself, or one of Alhora's times) from number `from` on.
static func run(w: World, from: int, under: Node3D = null) -> void:
	var h: Node3D = under if under else w
	var kept := {}
	_refs(w, kept, 0, {})
	var groups := {}
	var merged: Array[Node] = []
	var flat := {}
	for i in range(from, h.get_child_count()):
		var n := h.get_child(i)
		var many := n.get_class() == "MultiMeshInstance3D"
		if not many and n.get_class() != "MeshInstance3D" or n.get_script() != null or n.get_child_count() > 0 or kept.has(n.get_instance_id()) or not str(n.name).begins_with("@"):
			continue
		var g := n as GeometryInstance3D
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh if many else null
		if many and (mm == null or not n.has_meta(Models.PLACES) or kept.has(mm.get_instance_id())):
			continue
		var mesh: Mesh = mm.mesh if many else (n as MeshInstance3D).mesh
		if mesh == null or not mesh is ArrayMesh or not g.visible or g.visibility_range_end > 0.0 or g.visibility_range_begin > 0.0 or g.layers != 1:
			continue
		var looks := []
		for s in mesh.get_surface_count():
			var mat: Material = g.material_override if g.material_override else mesh.surface_get_material(s)
			var look: Variant = null if mat and kept.has(mat.get_instance_id()) else _look(mat)
			if look != null and look[0] == _still and g.has_meta(TONE):
				look = _toned(look, g.get_meta(TONE))
			looks.append(look)
		if looks.is_empty() or looks.has(null):
			continue
		var places: Array[Transform3D] = []
		if many:
			for at: Transform3D in n.get_meta(Models.PLACES):
				places.append(g.transform * at)
		else:
			places.append(g.transform)
		var own := mesh.get_aabb()
		if not many:
			var box := g.transform * own
			if maxf(box.size.x, box.size.z) > HUGE:
				_dress(n as MeshInstance3D, looks)
				continue
		for at in places:
			var box := at * own
			var c := box.get_center()
			var cell := Vector2i(floori(c.x / CELL), floori(c.z / CELL))
			var small := maxf(box.size.x, maxf(box.size.y, box.size.z)) < SMALL or g.has_meta(TILL)
			for s in looks.size():
				var look: Array = looks[s]
				var till := 0.0 # (a small thing: it leaves by itself, the smaller the sooner)
				if small:
					var by: Array = SMALL_SIGHT[clampi(Game.quality, 0, 2)]
					till = float(g.get_meta(TILL)) if g.has_meta(TILL) else clampf(box.size.length() * float(by[0]), float(by[1]), float(by[2]))
				var key := [cell, look[0], g.cast_shadow, small]
				if not groups.has(key):
					groups[key] = []
				(groups[key] as Array).append([mesh, s, at, look, Vector3(c.x, box.position.y, c.z), till])
		merged.append(n)
	var lamps := _lamps(w, STILL)
	for key: Array in groups.keys():
		_split(groups, key, CELL, lamps)
	for key: Array in groups:
		var out := MeshInstance3D.new()
		out.name = "Batch"
		var alone: bool = key[3] and key[1] == _still
		out.mesh = _merge(groups[key], flat, key[1], key[1] != _still, 0, alone)
		out.cast_shadow = key[2]
		if key[3]:
			var most := 0.0
			for part: Array in groups[key]:
				most = maxf(most, part[5])
			out.visibility_range_end = most + out.mesh.get_aabb().size.length() * 0.5
		h.add_child(out)
	if h == w:
		_lay_ground(w, from, merged)
	for n in merged:
		h.remove_child(n)
		n.free()


## The land is laid in patches of 24 m because of the lamps on it (MapBuilder.ground). Where few reach,
## four of them are one.
static func _lay_ground(w: World, from: int, merged: Array[Node]) -> void:
	var lamps := _lamps(w, GROUND)
	var squares := {}
	for i in range(from, w.get_child_count()):
		var n := w.get_child(i)
		if n.get_class() != "MeshInstance3D" or (n as MeshInstance3D).layers != GROUND or not (n as MeshInstance3D).material_override is ShaderMaterial or n.get_child_count() > 0:
			continue
		var patch := n as MeshInstance3D
		var c := patch.transform * patch.get_aabb().get_center()
		var key := [Vector2i(floori(c.x / CELL), floori(c.z / CELL)), patch.material_override]
		if not squares.has(key):
			squares[key] = []
		(squares[key] as Array).append(patch)
	for key: Array in squares:
		var patches: Array = squares[key]
		var box := AABB()
		for i in patches.size():
			var b: AABB = patches[i].transform * patches[i].get_aabb()
			box = b if i == 0 else box.merge(b)
		if patches.size() < 2 or _reached(box, lamps) > MOST_LAMPS:
			continue
		var st := SurfaceTool.new()
		for patch: MeshInstance3D in patches:
			if patch.mesh.get_surface_count() > 0:
				st.append_from(patch.mesh, 0, patch.transform)
			merged.append(patch)
		var out := MeshInstance3D.new()
		out.name = "Land"
		out.mesh = st.commit()
		out.material_override = key[1]
		out.layers = GROUND
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(out)


## Every lamp on the map, as a sphere: [where, how far].
static func _lamps(w: World, layer := 1) -> Array:
	var out := []
	for l: OmniLight3D in w.find_children("*", "OmniLight3D", true, false):
		if l.is_inside_tree() and l.omni_range > 0.0 and l.light_cull_mask & layer:
			out.append([l.global_position, l.omni_range])
	return out


static func _reached(box: AABB, lamps: Array) -> int:
	var count := 0
	for lamp: Array in lamps:
		var near := (lamp[0] as Vector3).clamp(box.position, box.end)
		if near.distance_to(lamp[0]) < float(lamp[1]):
			count += 1
	return count


## A square that more lamps reach than one thing may be lit by is cut in four, and again: each quarter is
## then lit by all of its own.
static func _split(groups: Dictionary, key: Array, size: float, lamps: Array) -> void:
	var list: Array = groups[key]
	if list.size() < 2 or size < 7.0:
		return
	var box := AABB()
	for i in list.size():
		var part: Array = list[i]
		var b := (part[2] as Transform3D) * (part[0] as Mesh).get_aabb()
		box = b if i == 0 else box.merge(b)
	if _reached(box, lamps) <= MOST_LAMPS:
		return
	groups.erase(key)
	var made := {}
	var middle := box.get_center()
	for part: Array in list:
		var c := ((part[2] as Transform3D) * (part[0] as Mesh).get_aabb()).get_center()
		var quarter := key.duplicate()
		quarter.append(Vector2i(int(c.x > middle.x), int(c.z > middle.z)))
		if not groups.has(quarter):
			groups[quarter] = []
			made[quarter] = true
		(groups[quarter] as Array).append(part)
	for quarter: Array in made:
		_split(groups, quarter, size * 0.5, lamps)


## The look a plain material gets once merged, or null if a thing wearing it must be left alone.
static func _look(mat: Material) -> Variant:
	if mat != null and mat == _clear:
		return [mat, Color.WHITE, true]
	if not mat is BaseMaterial3D:
		return null
	if not _looks.has(mat):
		var m := mat as BaseMaterial3D
		if m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or m.fixed_size or m.grow:
			_looks[mat] = null
		elif m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.cull_mode != BaseMaterial3D.CULL_BACK or m.emission_enabled or m.normal_enabled or m.rim_enabled or m.disable_fog or m.metallic > 0.05 or m.roughness < 0.5 or m.uv1_triplanar or m.next_pass:
			_looks[mat] = [mat, Color.WHITE, true] # merged with its own kind, as it is
		elif m.albedo_texture and _palette(m.albedo_texture) == null:
			_looks[mat] = [mat, Color.WHITE, true]
		else:
			_looks[mat] = [still(), m.albedo_color.srgb_to_linear(), m.vertex_color_use_as_albedo, m.albedo_texture]
	return _looks[mat]


## The bought models (houses, stalls, trees) are coloured from a little picture of swatches: each corner
## takes its own swatch's colour, and they merge with everything else.
static func _palette(tex: Texture2D) -> Image:
	if not _palettes.has(tex):
		var picture := tex.get_image()
		if picture and picture.is_compressed() and picture.decompress() != OK:
			picture = null
		_palettes[tex] = picture
	return _palettes[tex]


static func _toned(look: Array, tone: Color) -> Array:
	var key := [look, tone]
	if not _tones.has(key):
		var out := look.duplicate()
		out[1] = (look[1] as Color) * tone
		_tones[key] = out
	return _tones[key]


static func still() -> ShaderMaterial:
	if _still == null:
		_still = ShaderMaterial.new()
		_still.shader = load("res://assets/shaders/still.gdshader")
		_still.set_shader_parameter("grain", load("res://assets/sprites/wall_grain.png"))
	return _still


## The same for what no fog may hide: towers, the fort (still_clear.gdshader).
static func still_clear() -> ShaderMaterial:
	if _clear == null:
		_clear = ShaderMaterial.new()
		_clear.shader = load("res://assets/shaders/still_clear.gdshader")
		_clear.set_shader_parameter("grain", load("res://assets/sprites/wall_grain.png"))
	return _clear


## A thing too big to merge still wears the look, if its colours are its own.
static func _dress(mi: MeshInstance3D, looks: Array) -> void:
	for s in looks.size():
		var look: Array = looks[s]
		if look[0] == _still and look[1] == Color.WHITE and look[2] and not look[3] and not mi.material_override:
			mi.set_surface_override_material(s, look[0])


## A gate's row of planks: it is moved and hidden, so it stays itself, but it wears what the walls do.
static func wear(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		mi.set_surface_override_material(s, still())
	mi.layers = STILL | 32 # (as World._stand_in_baked_light has it)


## Many copies of a few meshes in vertex colours, as one mesh. parts: [[Mesh, [Transform3D, ...]], ...].
static func fuse(parts: Array, mat: Material) -> ArrayMesh:
	var all := []
	var look := [mat, Color.WHITE, true, null]
	for part: Array in parts:
		if (part[0] as Mesh).get_surface_count() > 0:
			for at: Transform3D in part[1]:
				all.append([part[0], 0, at, look, at.origin, 0.0])
	return _merge(all, {}, mat, false, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES, true) # (LL-122)


## parts: [Mesh, surface, Transform3D, look, its foot, how far it is seen]. Rooted, the last two are written with it.
static func _merge(parts: Array, flat: Dictionary, mat: Material, textured := mat != _still, form := 0, rooted := false) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var feet := PackedVector2Array()
	for part: Array in parts:
		var look: Array = part[3]
		var xf: Transform3D = part[2]
		var size := xf.basis.determinant()
		if is_zero_approx(size):
			continue
		var from := [part[0], part[1], look, size < 0.0]
		if not flat.has(from):
			flat[from] = _flatten(part[0], part[1], look, size < 0.0)
		var a: Array = flat[from]
		verts.append_array(xf * (a[0] as PackedVector3Array))
		normals.append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (a[1] as PackedVector3Array))
		colours.append_array(_turned(a, xf) if mat == _still or mat == _clear else a[2])
		if textured:
			uvs.append_array(a[3])
		if rooted:
			var foot: Vector3 = part[4]
			var one := PackedVector2Array()
			one.resize((a[0] as PackedVector3Array).size())
			one.fill(Vector2(foot.x, foot.z))
			uvs.append_array(one)
			one.fill(Vector2(foot.y, part[5]))
			feet.append_array(one)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	if textured or rooted:
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	if rooted:
		arrays[Mesh.ARRAY_TEX_UV2] = feet
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, form)
	mesh.surface_set_material(0, mat)
	return mesh


## The colours of a piece set down turned: a level face's wood lies by the world's axes (Grain), so there its way
## turns with it. (An upright one's goes by the face's own.)
static func _turned(a: Array, xf: Transform3D) -> PackedColorArray:
	var own: PackedColorArray = a[2]
	var yaw := atan2(-xf.basis.x.z, xf.basis.x.x)
	if absf(yaw) < 0.05:
		return own
	if a.size() < 5:
		var level := PackedInt32Array()
		var up: PackedVector3Array = a[1]
		for i in own.size():
			var kind := roundi(own[i].a * 255.0)
			if kind != 255 and kind >> 5 in [Grain.WOOD, Grain.BOARDS] and absf(up[i].y) > Grain.LEVEL:
				level.append(i)
		a.append(level)
	if (a[4] as PackedInt32Array).is_empty():
		return own
	var out := own.duplicate()
	var steps := roundi(-yaw / PI * 32.0)
	for i in a[4] as PackedInt32Array:
		var code := roundi(own[i].a * 255.0)
		out[i].a = ((code & 0xe0) | posmod((code & 31) + steps, 32)) / 255.0
	return out


## A surface with every corner written out: [places, normals, colours, uvs]. Mirrored, each triangle runs
## the other way round, since a mirrored thing shows its back.
static func _flatten(mesh: Mesh, s: int, look: Array, mirrored: bool) -> Array:
	var a := mesh.surface_get_arrays(s)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c := PackedColorArray()
	if look[2] and a[Mesh.ARRAY_COLOR] != null:
		c = a[Mesh.ARRAY_COLOR]
	else:
		c.resize(v.size())
		c.fill(Color.WHITE)
	var tone: Color = look[1]
	if tone != Color.WHITE:
		for i in c.size():
			c[i] = c[i] * tone
	var uv := PackedVector2Array()
	if a[Mesh.ARRAY_TEX_UV] != null:
		uv = a[Mesh.ARRAY_TEX_UV]
	uv.resize(v.size())
	var bought: PackedColorArray # its picture's own colours, before any tone
	if look.size() > 3 and look[3]:
		var picture := _palette(look[3])
		var size := picture.get_size()
		bought = PackedColorArray()
		bought.resize(c.size())
		for i in c.size():
			var at := Vector2i((uv[i] - uv[i].floor()) * Vector2(size)).clamp(Vector2i.ZERO, size - Vector2i.ONE)
			bought[i] = picture.get_pixelv(at)
			c[i] = c[i] * bought[i].srgb_to_linear()
			c[i].a = 1.0
	var index := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null:
		index = a[Mesh.ARRAY_INDEX]
	if mirrored and index.is_empty():
		index.resize(v.size())
		for i in v.size():
			index[i] = i
	if mirrored:
		for i in range(0, index.size() - 2, 3):
			var t := index[i + 1]
			index[i + 1] = index[i + 2]
			index[i + 2] = t
	if not index.is_empty():
		var fv := PackedVector3Array()
		var fn := PackedVector3Array()
		var fc := PackedColorArray()
		var fu := PackedVector2Array()
		var fb := PackedColorArray()
		for i in index:
			fv.append(v[i])
			fn.append(n[i])
			fc.append(c[i])
			fu.append(uv[i])
			if not bought.is_empty():
				fb.append(bought[i])
		if look.size() > 3 and look[3]:
			_grain(fv, fb, fc)
		return [fv, fn, fc, fu]
	if look.size() > 3 and look[3]:
		_grain(v, bought, c)
	return [v, n, c, uv]


## The wood of a bought model (barrels, crates, carts, trunks): one family of browns, from red to tan. Its greys are
## iron, and left alone.
static func _grain(v: PackedVector3Array, picture: PackedColorArray, c: PackedColorArray) -> void:
	for i in range(0, v.size() - 2, 3):
		var col := picture[i]
		if col.r < 0.3 or col.g < col.r * 0.49 or col.g > col.r * 0.7 or col.b < col.r * 0.36 or col.b > col.r * 0.5:
			continue
		var facing := (v[i + 2] - v[i]).cross(v[i + 1] - v[i])
		if facing.is_zero_approx():
			continue
		var alpha := Grain.code(Grain.WOOD, facing.normalized(), Grain.way_of(v[i], v[i + 1], v[i + 2]))
		for k in 3:
			c[i + k].a = alpha


## Every node, MultiMesh and material a script holds, however deep: in its own variables, in arrays and dictionaries, and in the
## variables of whatever scripts those hold.
static func _refs(v: Variant, out: Dictionary, depth: int, seen: Dictionary) -> void:
	if depth > 8:
		return
	if v is Object:
		if not is_instance_valid(v):
			return
		var o := v as Object
		if seen.has(o.get_instance_id()):
			return
		seen[o.get_instance_id()] = true
		if o is Node or o is MultiMesh or o is Material:
			out[o.get_instance_id()] = true
		if o.get_script() == null or o is Script or o is Resource:
			return
		for prop: Dictionary in o.get_property_list():
			if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and int(prop["type"]) in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY, TYPE_NIL]:
				_refs(o.get(prop["name"]), out, depth + 1, seen)
	elif v is Array:
		for e: Variant in v:
			if e is Object or e is Array or e is Dictionary:
				_refs(e, out, depth + 1, seen)
	elif v is Dictionary:
		for k: Variant in v:
			if k is Object:
				_refs(k, out, depth + 1, seen)
			var e: Variant = v[k]
			if e is Object or e is Array or e is Dictionary:
				_refs(e, out, depth + 1, seen)
