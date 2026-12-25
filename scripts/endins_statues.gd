class_name EndinsStatues
extends Node3D
## The guardians of Endins as they stand by day, on their plinths, wherever nobody is near enough to hurt them: one drawing
## for all of a kind in a region. EndinsWar says which still stand and which have got up (`show_up`).

var world: World
var places: Array[Dictionary] = [] # region, kind, at, yaw, and which of its region's it is (n)
var by_region: Array = [] # of each region, the numbers of its own in `places`
var _groups := {} # "region|kind" -> [MultiMeshInstance3D, numbers]
var _up := PackedByteArray()


func _init(w: World) -> void:
	world = w
	name = "Statues"
	for i in EndinsLand.COUNT:
		by_region.append(PackedInt32Array())


## One more, with its plinth (MapEndins). At most 30 in a region (one bit each, in a number).
func add(region: int, kind: String, at: Vector3, yaw: float) -> void:
	var own: PackedInt32Array = by_region[region]
	if own.size() >= 30:
		return
	places.append({"region": region, "kind": kind, "at": at, "yaw": yaw, "n": own.size()})
	own.append(places.size() - 1)
	by_region[region] = own


func _ready() -> void:
	_up.resize(places.size())
	var lists := {}
	for k in places.size():
		var key := "%d|%s" % [places[k]["region"], places[k]["kind"]]
		if not lists.has(key):
			lists[key] = PackedInt32Array()
		var list: PackedInt32Array = lists[key]
		list.append(k)
		lists[key] = list
	for key: String in lists:
		var list: PackedInt32Array = lists[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = EndinsModels.statue(key.get_slice("|", 1))
		mm.instance_count = list.size()
		var node := MultiMeshInstance3D.new()
		node.name = key.replace("|", "_")
		node.multimesh = mm
		node.material_override = EndinsModels.stone_material()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_groups[key] = [node, list]
		var over := AABB()
		for n in list.size():
			mm.set_instance_transform(n, _stands(list[n]))
			over = AABB(_stands(list[n]).origin, Vector3.ZERO) if n == 0 else over.expand(_stands(list[n]).origin)
		# Measured from the middle of them all: without half of what they spread over, those near by went too (LL-157).
		node.visibility_range_end = [110.0, 150.0, 200.0][clampi(Game.quality, 0, 2)] + over.size.length() * 0.5


func _stands(k: int) -> Transform3D:
	var kind: String = places[k]["kind"]
	return Transform3D(Basis(Vector3.UP, places[k]["yaw"]).scaled(Vector3.ONE * float(ZombieDefs.ALL[kind]["scale"])), places[k]["at"])


## Whether a statue is drawn here: it still stands, and has no body of its own just now.
func show_up(k: int, on: bool) -> void:
	if (_up[k] == 0) == on:
		return
	_up[k] = 0 if on else 1
	var group: Array = _groups["%d|%s" % [places[k]["region"], places[k]["kind"]]]
	var n := (group[1] as PackedInt32Array).find(k)
	(group[0] as MultiMeshInstance3D).multimesh.set_instance_transform(n, _stands(k) if on else Transform3D(Basis.from_scale(Vector3.ZERO), places[k]["at"]))
