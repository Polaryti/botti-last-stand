extends Node
## Writes every face that stands on a map, with its colour, for tools/faults/faults.cpp. Run by
## tools/map_faults.py:  -- <map file> <where to>

const MOVES := ["Player", "Zombie", "Ally", "Pickup", "Projectile"]
const FLIES := ["Moored", "StarSplinter", "Airship", "AlhoraClock", "InnerSun"] # by name or by script: what is held up by nothing, and should be


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene := args[0].replace("_then.tscn", ".tscn")
	Game.quality_auto = false
	Game.quality = 2
	Game.mode = LightBake.mode_of(args[0])
	Game.fort_map = scene.get_file().get_basename()
	Game.test_map = scene
	var w := World.new()
	add_child(w)
	w.setup(Game.mode)
	if w.times:
		w.times.stand(AlhoraLand.THEN if scene != args[0] else AlhoraLand.NOW)
	var out := FileAccess.open(args[1], FileAccess.WRITE)
	var t := w.terrain
	out.store_32(t.half_extent)
	out.store_32(t.vertices_per_side)
	out.store_buffer(t.visual.to_byte_array())
	out.store_buffer(t.walk.to_byte_array())
	var count := 0
	for n in w.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or _moves(g, w) or g.visibility_range_begin > 0.0:
			continue
		count += _write(g, out, _flies(g, w))
	out.close()
	print("DUMPED %s: %d faces" % [args[0].get_file(), count])
	get_tree().quit()


func _moves(n: Node, w: World) -> bool:
	while n and n != w:
		var s: Script = n.get_script()
		if s and str(s.get_global_name()) in MOVES or w.astra_war and n in w.astra_war.ships:
			return true
		n = n.get_parent()
	return false


func _flies(n: Node, w: World) -> bool:
	while n and n != w:
		var s: Script = n.get_script()
		if str(n.name) in FLIES or s and str(s.get_global_name()) in FLIES:
			return true
		n = n.get_parent()
	return false


## What can be told of one face: three corners, its colour, and 1 if a shader parts it from others in its plane,
## and 2 more if it flies. What one looks through is left out.
func _write(g: GeometryInstance3D, out: FileAccess, flies: bool) -> int:
	var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else (g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh else null
	if mesh == null:
		return 0
	var places: Array[Transform3D] = []
	if g is MultiMeshInstance3D:
		for at: Transform3D in g.get_meta(Models.PLACES, []):
			places.append(g.global_transform * at)
		if places.is_empty() or g.visibility_range_end > 0.0 and g.visibility_range_end < 50.0:
			return 0
	else:
		places.append(g.global_transform)
	var count := 0
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var mat: Material = (g as MeshInstance3D).get_active_material(s) if g is MeshInstance3D else g.material_override if g.material_override else mesh.surface_get_material(s)
		var solid := true
		var tint := Color.WHITE
		var apart := false # drawn by a shader that parts what lies in one plane (apart.gdshaderinc)
		if mat is BaseMaterial3D:
			var m := mat as BaseMaterial3D
			solid = m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED
			tint = m.albedo_color
		elif mat is ShaderMaterial:
			var kind := (mat as ShaderMaterial).shader.resource_path.get_file().get_basename()
			if kind in ["ground", "water", "sky", "sea", "sea_ice", "mist", "aurora"]:
				continue
			solid = kind in ["still", "still_clear", "turning", "flora_sway"]
			apart = kind in ["still", "still_clear", "turning"]
		if not solid:
			continue
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var at: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var many := at.size() if not at.is_empty() else v.size()
		for place in places:
			var p := place * v
			var bytes := PackedFloat32Array()
			bytes.resize((many / 3) * 13)
			var k := 0
			for i in range(0, many - many % 3, 3):
				var col := tint
				for e in 3:
					var j := at[i + e] if not at.is_empty() else i + e
					bytes[k] = p[j].x
					bytes[k + 1] = p[j].y
					bytes[k + 2] = p[j].z
					k += 3
					if e == 0 and not c.is_empty():
						col = tint * c[j]
				bytes[k] = col.r
				bytes[k + 1] = col.g
				bytes[k + 2] = col.b
				bytes[k + 3] = (1.0 if apart else 0.0) + (2.0 if flies else 0.0)
				k += 4
			out.store_buffer(bytes.to_byte_array())
			count += many / 3
	return count
