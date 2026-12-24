class_name RigFuse
extends Node
## Bodies are made of many small pieces, and every piece is a draw call: a cultist was 13, a hound 17.
## They are drawn as one mesh per material instead, two ways (DEC-034):
##   - wear(): gear worn on a skeleton's bones is skinned to those bones, once. It then costs nothing to
##     move: the body's own animation carries it.
##   - follow(): a creature built on pivots (MesenllaModels) keeps its pivots and pieces, so everything
##     that poses it goes on working, but its pieces are not drawn (layers 0): one mesh per material,
##     with a bone for each piece, is, and this node puts the bones where the pieces are.
## Both keep the look exactly. A piece that something handles by itself later (dropped at death, hidden,
## of a shader that reads its own shape) must be left out of the list.

const FUR := preload("res://assets/shaders/fur.gdshader")
const LEAST := 5 # a creature with fewer pieces of a material than this is left as it is
const NEAR := 26.0 # metres from the eye within which the pose is followed every frame
const FAR := 48.0 # and beyond which it is followed only every fourth

static var _worn := {} # key -> [Mesh, Skin, bones] made once for every body dressed alike
static var _shapes := {} # key -> Mesh, one bone to a piece
static var _furs := {} # a fur material -> the same, for a fused mesh

var _pieces: Array[MeshInstance3D] = []
var _shown := PackedByteArray()
var _bones: RID
var _root: Node3D
static var _looked := -1
static var _eye_of := 0
static var _eye := false
static var _eye_at := Vector3.ZERO
static var _eye_way := Vector3.FORWARD
var _drawn: Array[MeshInstance3D] = []
var _count := 0


## Gear on bones, fused: `pieces` hang from BoneAttachment3Ds of the skeleton. Returns what is drawn in
## their place, and frees them. `key` names the outfit, so its meshes are made once.
static func wear(skeleton: Skeleton3D, pieces: Array[MeshInstance3D], key: String) -> Array[MeshInstance3D]:
	var groups := {}
	for piece in pieces:
		var holder := piece.get_parent() as BoneAttachment3D
		if holder == null or piece.mesh == null or not piece.mesh is ArrayMesh or piece.get_child_count() > 0:
			continue
		for s in piece.mesh.get_surface_count():
			var mat: Material = piece.material_override if piece.material_override else piece.mesh.surface_get_material(s)
			if not mat is BaseMaterial3D:
				continue
			if not groups.has(mat):
				groups[mat] = []
			(groups[mat] as Array).append([piece, s, holder.bone_name])
	var out: Array[MeshInstance3D] = []
	var gone := {}
	for mat: Material in groups:
		var list: Array = groups[mat]
		if list.size() < 2:
			continue # (already one call)
		var id := "%s|%d|%d" % [key, mat.get_instance_id(), list.size()]
		if not _worn.has(id):
			var skin := Skin.new()
			var binds := {}
			var parts := []
			for e: Array in list:
				if not binds.has(e[2]):
					binds[e[2]] = binds.size()
					skin.add_named_bind(e[2], Transform3D.IDENTITY)
				parts.append([(e[0] as MeshInstance3D).mesh, e[1], (e[0] as MeshInstance3D).transform, binds[e[2]]])
			var mesh := _fuse(parts)
			mesh.surface_set_material(0, _body(mat))
			_worn[id] = [mesh, skin]
		var first: MeshInstance3D = list[0][0]
		var mi := MeshInstance3D.new()
		mi.name = "Worn"
		mi.mesh = _worn[id][0]
		mi.skin = _worn[id][1]
		mi.material_override = first.material_override
		mi.cast_shadow = first.cast_shadow
		mi.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4)) # (the skeleton's own units)
		skeleton.add_child(mi)
		mi.skeleton = NodePath("..")
		out.append(mi)
		for e: Array in list:
			gone[e[0]] = true
	for piece: MeshInstance3D in gone:
		var holder := piece.get_parent()
		holder.remove_child(piece)
		piece.free()
		if holder.get_child_count() == 0:
			holder.get_parent().remove_child(holder)
			holder.free()
	return out


## A creature on pivots, fused: returns the node that follows it, or null if it is not worth it.
static func follow(root: Node3D, pieces: Array[MeshInstance3D], key: String) -> RigFuse:
	var groups := {}
	for piece in pieces:
		if piece.mesh == null or piece.skin or piece.layers == 0 or piece.get_script() != null or piece.mesh.get_surface_count() != 1:
			continue
		var mat: Material = piece.material_override if piece.material_override else piece.mesh.surface_get_material(0)
		if mat is BaseMaterial3D:
			var plain := mat as BaseMaterial3D
			if plain.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or plain.albedo_texture:
				continue
		elif not (mat is ShaderMaterial and ((mat as ShaderMaterial).shader == FUR or mat in [LowPoly.body_material(), MagitechLook.crystal_material(), AstraModels.light_material()])):
			continue
		var g := [mat, piece.cast_shadow]
		if not groups.has(g):
			groups[g] = []
		(groups[g] as Array).append(piece)
	var most := 0
	for g: Array in groups:
		most = maxi(most, (groups[g] as Array).size())
	if most < LEAST:
		return null
	var fuse := RigFuse.new()
	fuse._root = root
	var made := 0
	for g: Array in groups:
		var list: Array = groups[g]
		if list.size() < 2:
			continue
		var id := "%s|%d|%d" % [key, made, list.size()]
		for p: MeshInstance3D in list:
			id += "|%d" % p.mesh.get_instance_id()
		if not _shapes.has(id):
			var parts := []
			for i in list.size():
				parts.append([(list[i] as MeshInstance3D).mesh, 0, Transform3D.IDENTITY, fuse._pieces.size() + i])
			var mesh := _fuse(parts, g[0] is ShaderMaterial and (g[0] as ShaderMaterial).shader == FUR)
			mesh.surface_set_material(0, _body(g[0]))
			_shapes[id] = mesh
		var mi := MeshInstance3D.new()
		mi.name = "Fused"
		# It is drawn where its pieces are: nothing may move, hide or shrink it by itself (LL-101).
		mi.set_meta("fused", true)
		mi.set_meta("rest", Transform3D.IDENTITY)
		mi.set_meta("shown", true)
		mi.mesh = _shapes[id]
		mi.material_override = _body((list[0] as MeshInstance3D).material_override)
		mi.cast_shadow = g[1]
		fuse._drawn.append(mi)
		for p: MeshInstance3D in list:
			fuse._pieces.append(p)
			p.layers = 0
		made += 1
	fuse._shown.resize(fuse._pieces.size())
	fuse._shown.fill(1)
	root.add_child(fuse)
	for mi in fuse._drawn:
		root.add_child(mi)
	fuse._bones = RenderingServer.skeleton_create()
	RenderingServer.skeleton_allocate_data(fuse._bones, fuse._pieces.size())
	fuse._measure()
	return fuse


## What a body's piece is drawn with once fused: plain colours take the bodies' own look, and fur reads where each point is on its own piece (assets/shaders/fur.gdshader): fused, from the mesh.
static func _body(mat: Material) -> Material:
	if mat == LowPoly.material():
		return LowPoly.body_material()
	if not mat is ShaderMaterial or (mat as ShaderMaterial).shader != FUR:
		return mat
	if not _furs.has(mat):
		var worn := mat.duplicate() as ShaderMaterial
		worn.set_shader_parameter("fused", true)
		_furs[mat] = worn
	return _furs[mat]


func drawn() -> Array[MeshInstance3D]:
	return _drawn


func _init() -> void:
	process_priority = 100 # after whoever poses the creature


func _enter_tree() -> void:
	if not _root.visibility_changed.is_connected(_seen_or_not):
		_root.visibility_changed.connect(_seen_or_not)
	set_process(_root.is_visible_in_tree())
	_attach.call_deferred() # (a MeshInstance3D lets go of any skeleton it has not found itself as it enters)


## One that is hidden (some fifty wait in the pools) takes no time at all; shown again, it is posed at once.
func _seen_or_not() -> void:
	var on := _root.is_visible_in_tree()
	set_process(on)
	if on:
		_pose()


func _attach() -> void:
	for mi in _drawn:
		RenderingServer.instance_attach_skeleton(mi.get_instance(), _bones)
	_pose()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _bones.is_valid():
		RenderingServer.free_rid(_bones)


func _process(_delta: float) -> void:
	_count += 1
	var now := Engine.get_process_frames()
	var view := get_viewport()
	if now != _looked or view.get_instance_id() != _eye_of: # (where the eye is, asked once a frame for all of them)
		_looked = now
		_eye_of = view.get_instance_id()
		var cam := view.get_camera_3d()
		_eye = cam != null
		if cam:
			_eye_at = cam.global_position
			_eye_way = -cam.global_basis.z
	if _eye:
		var off := _root.global_position - _eye_at
		var d2 := off.length_squared()
		if d2 > FAR * FAR:
			if (_count + get_instance_id()) % 4 != 0:
				return
		elif d2 > NEAR * NEAR and (_count + get_instance_id()) % 2 != 0:
			return
		# Behind the eye, and not near enough to reach into view.
		if d2 > 144.0 and off.dot(_eye_way) < 0.0 and _count % 8 != 0:
			return
	_pose()


func _pose() -> void:
	if not is_inside_tree():
		return
	var back := _root.global_transform.affine_inverse()
	for i in _pieces.size():
		var p := _pieces[i]
		if p.is_visible_in_tree():
			RenderingServer.skeleton_bone_set_transform(_bones, i, back * p.global_transform)
			_shown[i] = 1
		elif _shown[i] == 1:
			_shown[i] = 0
			RenderingServer.skeleton_bone_set_transform(_bones, i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


## A box that holds the creature in any pose: what it fills now, and half as much again all round.
func _measure() -> void:
	var box := AABB()
	for i in _pieces.size():
		var xf := _pieces[i].transform
		var up := _pieces[i].get_parent()
		while up != _root and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var b := xf * _pieces[i].mesh.get_aabb()
		box = b if i == 0 else box.merge(b)
	box = box.grow(maxf(1.0, box.get_longest_axis_size() * 0.5))
	for mi in _drawn:
		mi.custom_aabb = box


## Meshes as one, each part's vertices tied wholly to its bone. parts: [Mesh, surface, Transform3D, bone].
## `own`: each point also keeps its place and face in its own piece (CUSTOM0, CUSTOM1).
static func _fuse(parts: Array, own := false) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var places := PackedFloat32Array()
	var faces := PackedFloat32Array()
	for e: Array in parts:
		var a: Array = (e[0] as Mesh).surface_get_arrays(e[1])
		var xf: Transform3D = e[2]
		var turn := xf.basis.inverse().transposed()
		var v: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var n := PackedVector3Array()
		if a[Mesh.ARRAY_NORMAL] != null:
			n = a[Mesh.ARRAY_NORMAL]
			if not xf.basis.is_equal_approx(Basis.IDENTITY):
				for i in n.size():
					n[i] = (turn * n[i]).normalized()
		n.resize(v.size())
		var c := PackedColorArray()
		if a[Mesh.ARRAY_COLOR] != null:
			c = a[Mesh.ARRAY_COLOR]
		else:
			c.resize(v.size())
			c.fill(Color.WHITE)
		if a[Mesh.ARRAY_INDEX] != null and not (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			var flat_v := PackedVector3Array()
			var flat_n := PackedVector3Array()
			var flat_c := PackedColorArray()
			for i: int in a[Mesh.ARRAY_INDEX]:
				flat_v.append(v[i])
				flat_n.append(n[i])
				flat_c.append(c[i])
			v = flat_v
			n = flat_n
			c = flat_c
		if xf.basis.determinant() < 0.0:
			for i in range(0, v.size() - 2, 3):
				var t := v[i + 1]
				v[i + 1] = v[i + 2]
				v[i + 2] = t
				t = n[i + 1]
				n[i + 1] = n[i + 2]
				n[i + 2] = t
				var tc := c[i + 1]
				c[i + 1] = c[i + 2]
				c[i + 2] = tc
		verts.append_array(v)
		normals.append_array(n)
		colours.append_array(c)
		var b := PackedInt32Array()
		var w := PackedFloat32Array()
		b.resize(v.size() * 4)
		w.resize(v.size() * 4)
		for i in v.size():
			b[i * 4] = e[3]
			w[i * 4] = 1.0
		if own:
			for i in v.size():
				places.append_array([v[i].x, v[i].y, v[i].z, 0.0])
				faces.append_array([n[i].x, n[i].y, n[i].z, 0.0])
		bones.append_array(b)
		weights.append_array(w)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var flags := 0
	if own:
		arrays[Mesh.ARRAY_CUSTOM0] = places
		arrays[Mesh.ARRAY_CUSTOM1] = faces
		flags = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return out
